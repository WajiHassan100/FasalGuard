import '../../../../core/data/data_unavailable.dart';
import '../../../../core/data/demo_data_policy.dart';
import '../../../crops/domain/crop_repository.dart';
import '../../../diseases/domain/disease_repository.dart';
import '../../../scheduler/domain/spray_scheduler_service.dart';
import '../../../scheduler/domain/spray_task.dart';
import '../../../store/domain/product_repository.dart';
import '../../../weather/domain/karachi_time.dart';
import '../../../weather/domain/weather_forecast.dart';
import '../../../weather/domain/weather_unavailable.dart';
import '../../domain/agent_model.dart';
import '../../domain/agent_tool.dart';

/// Side-effect tool scheduling a weather-safe spray task on the farmer's calendar.
class ScheduleSprayTool extends AgentTool {
  ScheduleSprayTool({
    required this.spraySchedulerService,
    required this.cropRepository,
    required this.diseaseRepository,
    required this.productRepository,
    required this.readForecast,
  });

  final SpraySchedulerService spraySchedulerService;
  final CropRepository cropRepository;
  final DiseaseRepository diseaseRepository;
  final ProductRepository productRepository;
  final Future<WeatherForecast> Function() readForecast;

  @override
  String get name => 'schedule_spray';

  @override
  String get description =>
      'Schedules a spray task on the first weather-safe day on or after fromDate within the 7-day forecast using rule-based safety checks.';

  @override
  bool get sideEffect => true;

  @override
  Map<String, AgentParamSchema> get parameters => const <String, AgentParamSchema>{
        'cropId': AgentParamSchema.string(
          description: 'Crop ID: wheat, rice, cotton, sugarcane, or maize.',
          enumValues: <String>['wheat', 'rice', 'cotton', 'sugarcane', 'maize'],
        ),
        'diseaseId': AgentParamSchema.string(
          description: 'Optional catalog disease ID matching this crop.',
        ),
        'productId': AgentParamSchema.string(
          description: 'Optional catalog product ID to attach to the task.',
        ),
        'fromDate': AgentParamSchema.string(
          description:
              'Optional earliest search date (YYYY-MM-DD in Asia/Karachi). Defaults to today.',
        ),
        'reason': AgentParamSchema.string(
          description: 'Short clear reason why this spray task is scheduled.',
        ),
      };

  @override
  List<String> get requiredParameters => const <String>['cropId', 'reason'];

  @override
  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) async {
    final String cropId;
    final String? diseaseId;
    final String? productId;
    final String? fromDateRaw;
    final String reason;

    try {
      cropId = AgentToolArgs.requireString(args, 'cropId');
      diseaseId = AgentToolArgs.optionalString(args, 'diseaseId');
      productId = AgentToolArgs.optionalString(args, 'productId');
      fromDateRaw = AgentToolArgs.optionalString(args, 'fromDate');
      reason = AgentToolArgs.requireString(args, 'reason');
    } on ToolArgValidationException catch (e) {
      return ToolResult.failure(
        errorCode: e.errorCode,
        errorMessageForModel: e.message,
        stepSummary: AgentStepSummary(toolName: name, sideEffect: true),
      );
    }

    try {
      await cropRepository.getById(cropId);
    } on DataUnavailable {
      return ToolResult.failure(
        errorCode: 'unknownCrop',
        errorMessageForModel: 'Unknown cropId "$cropId".',
        stepSummary: AgentStepSummary(
          toolName: name,
          sideEffect: true,
          params: <String, String>{'cropId': cropId},
        ),
      );
    }

    if (diseaseId != null) {
      try {
        final disease = await diseaseRepository.getById(diseaseId);
        if (disease.cropId != cropId) {
          return ToolResult.failure(
            errorCode: 'diseaseCropMismatch',
            errorMessageForModel:
                'Disease "$diseaseId" belongs to crop "${disease.cropId}", not "$cropId".',
            stepSummary: AgentStepSummary(
              toolName: name,
              sideEffect: true,
              params: <String, String>{
                'cropId': cropId,
                'diseaseId': diseaseId,
              },
            ),
          );
        }
      } on DataUnavailable {
        return ToolResult.failure(
          errorCode: 'unknownDisease',
          errorMessageForModel: 'Unknown diseaseId "$diseaseId".',
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{'cropId': cropId},
          ),
        );
      }
    }

    if (productId != null) {
      try {
        await productRepository.getById(productId);
      } on DataUnavailable {
        return ToolResult.failure(
          errorCode: 'unknownProduct',
          errorMessageForModel: 'Unknown productId "$productId".',
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{'cropId': cropId},
          ),
        );
      }
    }

    final WeatherForecast forecast;
    try {
      forecast = await readForecast();
    } on WeatherUnavailable catch (e) {
      return ToolResult.failure(
        errorCode: 'weatherUnavailable',
        errorMessageForModel:
            'Weather forecast is unavailable (${e.reason.name}); cannot verify a safe spray day right now.',
        stepSummary: AgentStepSummary(
          toolName: name,
          sideEffect: true,
          params: <String, String>{'cropId': cropId},
        ),
      );
    } catch (_) {
      return ToolResult.failure(
        errorCode: 'weatherUnavailable',
        errorMessageForModel:
            'Weather forecast is unavailable; cannot schedule safely right now.',
        stepSummary: AgentStepSummary(
          toolName: name,
          sideEffect: true,
          params: <String, String>{'cropId': cropId},
        ),
      );
    }

    if (forecast.daily.isEmpty) {
      return ToolResult.failure(
        errorCode: 'weatherUnavailable',
        errorMessageForModel: 'No daily forecast days are available.',
        stepSummary: AgentStepSummary(
          toolName: name,
          sideEffect: true,
          params: <String, String>{'cropId': cropId},
        ),
      );
    }

    DateTime? parsedFromDate;
    if (fromDateRaw != null) {
      try {
        parsedFromDate =
            AgentToolArgs.parseKarachiDate(fromDateRaw, fieldName: 'fromDate');
      } on ToolArgValidationException catch (e) {
        return ToolResult.failure(
          errorCode: e.errorCode,
          errorMessageForModel: e.message,
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{'cropId': cropId},
          ),
        );
      }

      final minDay = KarachiTime.karachiDay(forecast.daily.first.date);
      final maxDay = KarachiTime.karachiDay(forecast.daily.last.date);
      final reqDay = KarachiTime.karachiDay(parsedFromDate);
      if (reqDay.isBefore(minDay) || reqDay.isAfter(maxDay)) {
        return ToolResult.failure(
          errorCode: 'dateOutOfForecastRange',
          errorMessageForModel:
              'fromDate "$fromDateRaw" is outside the active forecast (${AgentToolArgs.formatKarachiDate(minDay)} to ${AgentToolArgs.formatKarachiDate(maxDay)}).',
          stepSummary: AgentStepSummary(
            toolName: name,
            sideEffect: true,
            params: <String, String>{'cropId': cropId},
          ),
        );
      }
    }

    try {
      final result = await spraySchedulerService.scheduleSpray(
        cropId: cropId,
        diseaseId: diseaseId,
        productId: productId,
        fromDate: parsedFromDate,
        createdBy: SprayTaskSource.agent,
        agentReason: reason,
        forecastOverride: forecast,
      );

      final scheduledDateStr =
          AgentToolArgs.formatKarachiDate(result.task.scheduledDate);
      final suitabilityReasons = result.daySuitability?.reasons
              .map((r) => r.name)
              .toList(growable: false) ??
          const <String>[];

      return ToolResult.success(
        data: <String, Object?>{
          'taskId': result.task.id,
          'cropId': result.task.cropId,
          'status': result.task.status.name,
          'scheduledDate': scheduledDateStr,
          'window': result.task.window.name,
          'windowHours': result.task.window == SprayWindowSlot.morning
              ? '06:00-10:00'
              : '16:00-19:00',
          'isSafe': result.isSafe,
          'suitabilityReasons': suitabilityReasons,
          'acres': result.task.acres,
          'hasDosage': result.task.dosage != null,
          if (result.task.dosage != null)
            'dosageDemoNote': DemoDataPolicy.defaultDosageSourceNote,
        },
        stepSummary: AgentStepSummary(
          toolName: name,
          sideEffect: true,
          params: <String, String>{
            'cropId': result.task.cropId,
            'date': scheduledDateStr,
          },
        ),
      );
    } on WeatherUnavailable catch (e) {
      return ToolResult.failure(
        errorCode: 'weatherUnavailable',
        errorMessageForModel:
            'Could not schedule spray because weather forecast is unavailable (${e.reason.name}).',
        stepSummary: AgentStepSummary(
          toolName: name,
          sideEffect: true,
          params: <String, String>{'cropId': cropId},
        ),
      );
    }
  }
}
