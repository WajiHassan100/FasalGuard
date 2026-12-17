import '../../../scheduler/domain/spray_scheduler_service.dart';
import '../../../weather/domain/weather_forecast.dart';
import '../../../weather/domain/weather_unavailable.dart';
import '../../domain/agent_model.dart';
import '../../domain/agent_tool.dart';

/// Read-only tool evaluating spray safety on a specific forecast date.
class CheckSpraySuitabilityTool extends AgentTool {
  CheckSpraySuitabilityTool({required this.readForecast});

  final Future<WeatherForecast> Function() readForecast;

  @override
  String get name => 'check_spray_suitability';

  @override
  String get description =>
      'Checks whether a specific YYYY-MM-DD date within the active forecast is safe, caution, or avoid for spraying.';

  @override
  Map<String, AgentParamSchema> get parameters => const <String, AgentParamSchema>{
        'date': AgentParamSchema.string(
          description: 'Calendar date in YYYY-MM-DD (Asia/Karachi) within the 7-day forecast.',
        ),
      };

  @override
  List<String> get requiredParameters => const <String>['date'];

  @override
  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) async {
    final String dateRaw;
    final DateTime parsedDay;
    try {
      dateRaw = AgentToolArgs.requireString(args, 'date');
      parsedDay = AgentToolArgs.parseKarachiDate(dateRaw, fieldName: 'date');
    } on ToolArgValidationException catch (e) {
      return ToolResult.failure(
        errorCode: e.errorCode,
        errorMessageForModel: e.message,
        stepSummary: AgentStepSummary(toolName: name),
      );
    }

    final WeatherForecast forecast;
    try {
      forecast = await readForecast();
    } on WeatherUnavailable catch (e) {
      return ToolResult.failure(
        errorCode: 'weatherUnavailable',
        errorMessageForModel:
            'Weather forecast is unavailable (${e.reason.name}). Inform the farmer and do not guess suitability.',
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{'date': dateRaw},
        ),
      );
    } catch (_) {
      return ToolResult.failure(
        errorCode: 'weatherUnavailable',
        errorMessageForModel:
            'Weather forecast could not be loaded right now.',
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{'date': dateRaw},
        ),
      );
    }

    final suitability =
        SpraySchedulerService.sprayWindowForDay(forecast, parsedDay);
    if (suitability == null) {
      final firstDate = forecast.daily.isEmpty
          ? null
          : AgentToolArgs.formatKarachiDate(forecast.daily.first.date);
      final lastDate = forecast.daily.isEmpty
          ? null
          : AgentToolArgs.formatKarachiDate(forecast.daily.last.date);
      return ToolResult.failure(
        errorCode: 'dateOutOfForecastRange',
        errorMessageForModel: firstDate != null && lastDate != null
            ? 'Date $dateRaw is outside the forecast range ($firstDate to $lastDate).'
            : 'No forecast days are available.',
        stepSummary: AgentStepSummary(
          toolName: name,
          params: <String, String>{'date': dateRaw},
        ),
      );
    }

    final formattedDate = AgentToolArgs.formatKarachiDate(parsedDay);
    final dailyMatch = forecast.daily.where(
      (d) => AgentToolArgs.formatKarachiDate(d.date) == formattedDate,
    );
    final dayForecast = dailyMatch.isEmpty ? null : dailyMatch.first;

    return ToolResult.success(
      data: <String, Object?>{
        'date': formattedDate,
        'level': suitability.level.name,
        'reasons':
            suitability.reasons.map((r) => r.name).toList(growable: false),
        'bestWindow': suitability.bestWindow == null
            ? null
            : '${suitability.bestWindow!.startHour.toString().padLeft(2, '0')}:00-${suitability.bestWindow!.endHour.toString().padLeft(2, '0')}:00',
        if (dayForecast != null) ...<String, Object?>{
          'rainProbPct': dayForecast.precipitationProbabilityMax,
          'windMaxKmh':
              double.parse(dayForecast.windSpeedMaxKmh.toStringAsFixed(1)),
          'tempMaxC': double.parse(dayForecast.tempMaxC.toStringAsFixed(1)),
          'isSimulated': dayForecast.isSimulated,
        },
        'isFromCache': forecast.isFromCache,
      },
      stepSummary: AgentStepSummary(
        toolName: name,
        params: <String, String>{'date': formattedDate},
      ),
    );
  }
}
