import '../../../../core/data/data_unavailable.dart';
import '../../../crops/domain/crop_repository.dart';
import '../../../mandi/domain/mandi_repository.dart';
import '../../../mandi/domain/price_trend.dart';
import '../../../profile/domain/farm_profile.dart';
import '../../../profile/domain/pakistan_cities.dart';
import '../../domain/agent_model.dart';
import '../../domain/agent_tool.dart';

/// Read-only tool retrieving demo mandi rate, trend, and nearest markets.
class GetMandiPriceTool extends AgentTool {
  GetMandiPriceTool({
    required this.mandiRepository,
    required this.cropRepository,
    required this.readFarmProfile,
  });

  final MandiRepository mandiRepository;
  final CropRepository cropRepository;
  final FarmProfile? Function() readFarmProfile;

  @override
  String get name => 'get_mandi_price';

  @override
  String get description =>
      'Gets the current recorded mandi rate per 40 kg maund, trend, staleness/source metadata, and nearest markets for a crop and city.';

  @override
  Map<String, AgentParamSchema> get parameters => const <String, AgentParamSchema>{
        'cropId': AgentParamSchema.string(
          description: 'Crop ID: wheat, rice, cotton, sugarcane, or maize.',
          enumValues: <String>['wheat', 'rice', 'cotton', 'sugarcane', 'maize'],
        ),
        'cityId': AgentParamSchema.string(
          description:
              'Optional city ID (e.g. multan, lahore). Defaults to the farmer\'s saved city.',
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
    final String? explicitCityId;
    try {
      cropId = AgentToolArgs.requireString(args, 'cropId');
      explicitCityId = AgentToolArgs.optionalString(args, 'cityId');
    } on ToolArgValidationException catch (e) {
      return ToolResult.failure(
        errorCode: e.errorCode,
        errorMessageForModel: e.message,
        stepSummary: AgentStepSummary(toolName: name),
      );
    }

    final resolvedCityId = explicitCityId ?? readFarmProfile()?.cityId;
    if (resolvedCityId == null) {
      return ToolResult.failure(
        errorCode: 'cityRequired',
        errorMessageForModel:
            'No city was provided and farm profile has no saved city. Ask the farmer which city mandi they want to check.',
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
            'City ID "$resolvedCityId" is not recognized. Supported cities include ${PakistanCities.all.map((c) => c.id).join(', ')}.',
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{'cropId': cropId, 'cityId': resolvedCityId},
        ),
      );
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
        days: 7,
        asOf: nowTime,
      );
      final trend = PriceTrend.compute(history.points);
      final nearest = await mandiRepository.getMarketRates(
        crop.id,
        city.id,
        limit: 3,
        asOf: nowTime,
      );

      final marketList = nearest
          .map(
            (m) => <String, Object?>{
              'marketName': context.resolveLocalized(m.market.names),
              'cityId': m.market.cityId,
              'distanceKm': double.parse(m.distanceKm.toStringAsFixed(1)),
              'pricePerMaund': m.pricePerMaund,
              'changePct': double.parse(m.changePct.toStringAsFixed(1)),
              'source': m.rate.source.id,
              'isDemo': m.rate.isDemo,
              'isStale': m.rate.isStale,
              'asOf': AgentToolArgs.formatKarachiDate(m.rate.asOf),
            },
          )
          .toList(growable: false);

      return ToolResult.success(
        data: <String, Object?>{
          'cropId': crop.id,
          'cropName': context.resolveLocalized(crop.names),
          'cityId': city.id,
          'cityName': context.resolveCityName(city),
          'pricePerMaund': rate.pricePerMaund,
          'unit': '${crop.mandiUnitKg} kg (${crop.mandiUnit})',
          'changePctVsYesterday': double.parse(rate.changePct.toStringAsFixed(1)),
          'trend': trend.direction.name,
          'trendSlopePctPerDay':
              double.parse(trend.slopePctPerDay.toStringAsFixed(2)),
          'nearestMarkets': marketList,
          'isSimulatedSpike': rate.isSimulatedSpike,
          'source': rate.source.id,
          'sourceNote': ?rate.sourceNote,
          'isDemo': rate.isDemo,
          'includesDemoHistory': history.includesDemo,
          'isStale': rate.isStale,
          'asOf': AgentToolArgs.formatKarachiDate(rate.asOf),
        },
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{'cropId': crop.id, 'cityId': city.id},
        ),
      );
    } on DataUnavailable catch (e) {
      return ToolResult.failure(
        errorCode: e.isNoPriceRecorded
            ? DataUnavailable.noPriceRecordedReason
            : 'unknownCropOrDataUnavailable',
        errorMessageForModel: e.isNoPriceRecorded
            ? 'No mandi price is currently recorded for $cropId in ${city.id}. Tell the farmer honestly that no price is recorded; never invent a price.'
            : 'Mandi data unavailable (${e.reason}). Do not invent a price.',
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{'cropId': cropId, 'cityId': city.id},
        ),
      );
    }
  }
}
