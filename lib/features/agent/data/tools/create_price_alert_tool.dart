import '../../../../core/data/data_unavailable.dart';
import '../../../crops/domain/crop_repository.dart';
import '../../../mandi/domain/mandi_repository.dart';
import '../../../mandi/domain/price_alert.dart';
import '../../../profile/domain/farm_profile.dart';
import '../../../profile/domain/pakistan_cities.dart';
import '../../domain/agent_model.dart';
import '../../domain/agent_tool.dart';

typedef CreatePriceAlertCallback = Future<CreatePriceAlertResult> Function({
  required String cropId,
  required String cityId,
  required int targetPrice,
  required int currentPrice,
  DateTime? now,
});

typedef EvaluateAlertsCallback = Future<List<PriceAlert>> Function([
  DateTime? now,
]);

/// Side-effect tool saving a target mandi price alert using UI validation rules.
class CreatePriceAlertTool extends AgentTool {
  CreatePriceAlertTool({
    required this.cropRepository,
    required this.mandiRepository,
    required this.readFarmProfile,
    required this.createAlert,
    required this.evaluateAlerts,
  });

  final CropRepository cropRepository;
  final MandiRepository mandiRepository;
  final FarmProfile? Function() readFarmProfile;
  final CreatePriceAlertCallback createAlert;
  final EvaluateAlertsCallback evaluateAlerts;

  @override
  String get name => 'create_price_alert';

  @override
  String get description =>
      'Creates a saved mandi target-price alert (sell when price >= targetPrice in PKR per 40 kg maund), enforcing the 50%-200% range and max 10 active alerts.';

  @override
  bool get sideEffect => true;

  @override
  Map<String, AgentParamSchema> get parameters => const <String, AgentParamSchema>{
        'cropId': AgentParamSchema.string(
          description: 'Crop ID: wheat, rice, cotton, sugarcane, or maize.',
          enumValues: <String>['wheat', 'rice', 'cotton', 'sugarcane', 'maize'],
        ),
        'targetPrice': AgentParamSchema.integer(
          description:
              'Whole-rupee target price in PKR per 40 kg maund (must be within 50% to 200% of current mandi price).',
          minimum: 1,
        ),
        'cityId': AgentParamSchema.string(
          description: 'Optional city ID (defaults to the farmer\'s saved city).',
        ),
      };

  @override
  List<String> get requiredParameters => const <String>['cropId', 'targetPrice'];

  @override
  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) async {
    final String cropId;
    final int targetPrice;
    final String? explicitCityId;

    try {
      cropId = AgentToolArgs.requireString(args, 'cropId');
      targetPrice = AgentToolArgs.requireInt(args, 'targetPrice');
      explicitCityId = AgentToolArgs.optionalString(args, 'cityId');
    } on ToolArgValidationException catch (e) {
      return ToolResult.failure(
        errorCode: e.errorCode,
        errorMessageForModel: e.message,
        stepSummary: AgentStepSummary(toolName: name, sideEffect: true),
      );
    }

    if (targetPrice <= 0) {
      return ToolResult.failure(
        errorCode: 'invalidTargetPrice',
        errorMessageForModel: 'targetPrice must be a positive integer in PKR.',
        stepSummary: AgentStepSummary(
          toolName: name,
          sideEffect: true,
          params: <String, String>{'cropId': cropId},
        ),
      );
    }

    final resolvedCityId = explicitCityId ?? readFarmProfile()?.cityId;
    if (resolvedCityId == null) {
      return ToolResult.failure(
        errorCode: 'cityRequired',
        errorMessageForModel:
            'No city was provided and no farm city is saved. Ask the farmer which city mandi to watch.',
        stepSummary: AgentStepSummary(
          toolName: name,
          sideEffect: true,
          params: <String, String>{'cropId': cropId},
        ),
      );
    }

    final city = PakistanCities.findById(resolvedCityId);
    if (city == null) {
      return ToolResult.failure(
        errorCode: 'unknownCity',
        errorMessageForModel: 'Unknown cityId "$resolvedCityId".',
        stepSummary: AgentStepSummary(
          toolName: name,
          sideEffect: true,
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

      final result = await createAlert(
        cropId: crop.id,
        cityId: city.id,
        targetPrice: targetPrice,
        currentPrice: rate.pricePerMaund,
        now: nowTime,
      );

      switch (result) {
        case CreatePriceAlertFailure(:final error, :final minAllowed, :final maxAllowed):
          return switch (error) {
            PriceAlertValidationError.nonPositiveTarget => ToolResult.failure(
                errorCode: 'invalidTargetPrice',
                errorMessageForModel: 'targetPrice must be greater than zero.',
                stepSummary: AgentStepSummary(
                  toolName: name,
                  sideEffect: true,
                  params: <String, String>{
                    'cropId': crop.id,
                    'cityId': city.id,
                  },
                ),
              ),
            PriceAlertValidationError.outOfRange => ToolResult.failure(
                errorCode: 'targetPriceOutOfRange',
                errorMessageForModel:
                    'Target Rs $targetPrice is outside the allowed range (Rs $minAllowed to Rs $maxAllowed) for current rate Rs ${rate.pricePerMaund}. Ask the farmer for a target inside that range.',
                stepSummary: AgentStepSummary(
                  toolName: name,
                  sideEffect: true,
                  params: <String, String>{
                    'cropId': crop.id,
                    'cityId': city.id,
                    'targetPrice': '$targetPrice',
                  },
                ),
              ),
            PriceAlertValidationError.maxActiveReached => ToolResult.failure(
                errorCode: 'maxActiveAlertsReached',
                errorMessageForModel:
                    'The farmer already has the maximum of 10 active price alerts. Ask them to cancel an older alert in the Mandi Advisor first.',
                stepSummary: AgentStepSummary(
                  toolName: name,
                  sideEffect: true,
                  params: <String, String>{
                    'cropId': crop.id,
                    'cityId': city.id,
                  },
                ),
              ),
          };
        case CreatePriceAlertSuccess(:final alert):
          final triggered = await evaluateAlerts(nowTime);
          final triggeredNow = triggered.any((item) => item.id == alert.id);
          return ToolResult.success(
            data: <String, Object?>{
              'alertId': alert.id,
              'cropId': crop.id,
              'cityId': city.id,
              'targetPricePerMaund': alert.targetPrice,
              'currentPricePerMaund': rate.pricePerMaund,
              'status': triggeredNow ? 'triggered' : 'active',
              'triggeredImmediately': triggeredNow,
              'isDemo': true,
            },
            stepSummary: AgentStepSummary(
              toolName: name,
              sideEffect: true,
              params: <String, String>{
                'cropId': crop.id,
                'cityId': city.id,
                'targetPrice': '${alert.targetPrice}',
              },
            ),
          );
      }
    } on DataUnavailable catch (e) {
      return ToolResult.failure(
        errorCode: 'dataUnavailable',
        errorMessageForModel: 'Could not create alert (${e.reason}).',
        stepSummary: AgentStepSummary(
          toolName: name,
          sideEffect: true,
          params: <String, String>{'cropId': cropId, 'cityId': city.id},
        ),
      );
    }
  }
}
