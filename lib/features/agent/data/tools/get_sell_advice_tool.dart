import '../../../../core/data/data_unavailable.dart';
import '../../../crops/domain/crop_repository.dart';
import '../../../mandi/domain/mandi_repository.dart';
import '../../../mandi/domain/price_alert.dart';
import '../../../mandi/domain/sell_advisor.dart';
import '../../../mandi/domain/sell_rules.dart';
import '../../../profile/domain/farm_profile.dart';
import '../../../profile/domain/pakistan_cities.dart';
import '../../domain/agent_model.dart';
import '../../domain/agent_tool.dart';

/// Read-only tool running the rule-based [SellAdvisor] against a target price.
class GetSellAdviceTool extends AgentTool {
  GetSellAdviceTool({
    required this.mandiRepository,
    required this.cropRepository,
    required this.readFarmProfile,
    required this.readPriceAlerts,
  });

  final MandiRepository mandiRepository;
  final CropRepository cropRepository;
  final FarmProfile? Function() readFarmProfile;
  final List<PriceAlert> Function() readPriceAlerts;

  @override
  String get name => 'get_sell_advice';

  @override
  String get description =>
      'Runs the rule-based Sell-Time Advisor (Sell Now / Hold / No conclusion) comparing the latest recorded mandi rate against a target price in PKR per maund.';

  @override
  Map<String, AgentParamSchema> get parameters => const <String, AgentParamSchema>{
        'cropId': AgentParamSchema.string(
          description: 'Crop ID: wheat, rice, cotton, sugarcane, or maize.',
          enumValues: <String>['wheat', 'rice', 'cotton', 'sugarcane', 'maize'],
        ),
        'targetPrice': AgentParamSchema.integer(
          description:
              'Optional target price in PKR per 40 kg maund. If omitted, uses an active saved price alert for that crop and city if one exists.',
          minimum: 1,
        ),
        'cityId': AgentParamSchema.string(
          description:
              'Optional city ID (defaults to the farmer\'s saved city).',
        ),
      };

  @override
  List<String> get requiredParameters => const <String>['cropId'];

  @override
  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) async {
    final String cropId;
    final int? explicitTarget;
    final String? explicitCityId;
    try {
      cropId = AgentToolArgs.requireString(args, 'cropId');
      explicitTarget = AgentToolArgs.optionalInt(args, 'targetPrice');
      explicitCityId = AgentToolArgs.optionalString(args, 'cityId');
    } on ToolArgValidationException catch (e) {
      return ToolResult.failure(
        errorCode: e.errorCode,
        errorMessageForModel: e.message,
        stepSummary: AgentStepSummary(toolName: name),
      );
    }

    if (explicitTarget != null && explicitTarget <= 0) {
      return ToolResult.failure(
        errorCode: 'invalidTargetPrice',
        errorMessageForModel: 'targetPrice must be greater than zero PKR.',
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{'cropId': cropId},
        ),
      );
    }

    final resolvedCityId = explicitCityId ?? readFarmProfile()?.cityId;
    if (resolvedCityId == null) {
      return ToolResult.failure(
        errorCode: 'cityRequired',
        errorMessageForModel:
            'No city was specified and no farm profile city is saved. Ask the farmer which city they sell in.',
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{'cropId': cropId},
        ),
      );
    }

    final city = PakistanCities.findById(resolvedCityId);
    if (city == null) {
      return ToolResult.failure(
        errorCode: 'unknownCity',
        errorMessageForModel:
            'City ID "$resolvedCityId" is not recognized. Ask the farmer for a valid city.',
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{'cropId': cropId, 'cityId': resolvedCityId},
        ),
      );
    }

    final int targetPrice;
    final String targetSource;
    if (explicitTarget != null) {
      targetPrice = explicitTarget;
      targetSource = 'user';
    } else {
      final matchingAlerts = readPriceAlerts().where(
        (a) =>
            a.status == PriceAlertStatus.active &&
            a.cropId == cropId &&
            a.cityId == city.id,
      );
      if (matchingAlerts.isEmpty) {
        return ToolResult.failure(
          errorCode: 'targetPriceRequired',
          errorMessageForModel:
              'No targetPrice was provided and no active price alert exists for $cropId in ${city.id}. Ask the farmer what target price in Rs per maund they want.',
          stepSummary: AgentStepSummary(
            toolName: name,
            params: <String, String>{'cropId': cropId, 'cityId': city.id},
          ),
        );
      }
      targetPrice = matchingAlerts.first.targetPrice;
      targetSource = 'activeAlert';
    }

    try {
      final crop = await cropRepository.getById(cropId);
      final nowTime = context.now();
      final rate = await mandiRepository.getCurrentPrice(
        crop.id,
        city.id,
        asOf: nowTime,
      );
      final history = await mandiRepository.getHistory(
        crop.id,
        city.id,
        days: 30,
        asOf: nowTime,
      );
      final nearestRates = await mandiRepository.getMarketRates(
        crop.id,
        city.id,
        limit: SellRules.defaultNearestMarketsLimit,
        asOf: nowTime,
      );

      final effectiveIsStale = rate.isStale || history.isStale;
      final decision = SellAdvisor.evaluate(
        currentPrice: rate.pricePerMaund,
        targetPrice: targetPrice,
        history: history.points,
        nearestRates: nearestRates,
        localCityId: city.id,
        asOf: nowTime,
        isStale: effectiveIsStale,
      );

      final better = decision.betterPriceNearby;
      return ToolResult.success(
        data: <String, Object?>{
          'cropId': crop.id,
          'cropName': context.resolveLocalized(crop.names),
          'cityId': city.id,
          'cityName': context.resolveCityName(city),
          'decision': decision.type.name,
          'reasonCodes':
              decision.reasons.map((r) => r.name).toList(growable: false),
          'currentPricePerMaund': rate.pricePerMaund,
          'targetPricePerMaund': targetPrice,
          'targetPriceSource': targetSource,
          'gapAmount': decision.gapAmount,
          'gapPercent': double.parse(decision.gapPercent.toStringAsFixed(1)),
          'trend': decision.trend.direction.name,
          'betterPriceNearby': better == null
              ? null
              : <String, Object?>{
                  'marketName':
                      context.resolveLocalized(better.marketRate.market.names),
                  'distanceKm': double.parse(
                    better.marketRate.distanceKm.toStringAsFixed(1),
                  ),
                  'pricePerMaund': better.marketRate.pricePerMaund,
                  'priceDeltaPkr': better.priceDeltaPkr,
                },
          'isSimulatedSpike': rate.isSimulatedSpike,
          'source': rate.source.id,
          'sourceNote': ?rate.sourceNote,
          'isDemo': rate.isDemo,
          'includesDemoHistory': history.includesDemo,
          'isStale': effectiveIsStale,
          'asOf': AgentToolArgs.formatKarachiDate(rate.asOf),
        },
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{
            'cropId': crop.id,
            'cityId': city.id,
            'targetPrice': '$targetPrice',
          },
        ),
      );
    } on DataUnavailable catch (e) {
      return ToolResult.failure(
        errorCode: e.isNoPriceRecorded
            ? DataUnavailable.noPriceRecordedReason
            : 'dataUnavailable',
        errorMessageForModel: e.isNoPriceRecorded
            ? 'No mandi price is currently recorded for $cropId in ${city.id}. Explain honestly that no price is recorded; never invent figures.'
            : 'Could not evaluate sell advice (${e.reason}). Do not invent figures.',
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{'cropId': cropId, 'cityId': city.id},
        ),
      );
    }
  }
}
