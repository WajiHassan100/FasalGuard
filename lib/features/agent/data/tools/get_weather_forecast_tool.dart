import 'dart:math' as math;

import '../../../weather/domain/spray_advisor.dart';
import '../../../weather/domain/weather_forecast.dart';
import '../../../weather/domain/weather_unavailable.dart';
import '../../domain/agent_model.dart';
import '../../domain/agent_tool.dart';

/// Read-only tool fetching the effective 7-day forecast with spray suitability.
class GetWeatherForecastTool extends AgentTool {
  GetWeatherForecastTool({required this.readForecast});

  final Future<WeatherForecast> Function() readForecast;

  @override
  String get name => 'get_weather_forecast';

  @override
  String get description =>
      'Gets the 7-day weather forecast and rule-based spray suitability for the farmer\'s saved city, including any active rain simulation notice.';

  @override
  Map<String, AgentParamSchema> get parameters => const <String, AgentParamSchema>{
        'days': AgentParamSchema.integer(
          description: 'Number of forecast days to return (1 to 7). Defaults to 7.',
          minimum: 1,
          maximum: 7,
        ),
      };

  @override
  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) async {
    final int daysRequested;
    try {
      daysRequested = AgentToolArgs.optionalInt(args, 'days') ?? 7;
    } on ToolArgValidationException catch (e) {
      return ToolResult.failure(
        errorCode: e.errorCode,
        errorMessageForModel: e.message,
        stepSummary: AgentStepSummary(toolName: name),
      );
    }

    if (daysRequested < 1 || daysRequested > 7) {
      return ToolResult.failure(
        errorCode: 'invalidArgument',
        errorMessageForModel: 'Parameter "days" must be between 1 and 7.',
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
            'Weather forecast is currently unavailable (${e.reason.name}). Inform the farmer honestly and do not invent weather values.',
        stepSummary: AgentStepSummary(toolName: name),
      );
    } catch (_) {
      return ToolResult.failure(
        errorCode: 'weatherUnavailable',
        errorMessageForModel:
            'Weather forecast could not be loaded right now. Tell the farmer weather is unavailable and do not invent figures.',
        stepSummary: AgentStepSummary(toolName: name),
      );
    }

    final limit = math.min(daysRequested, forecast.daily.length);
    var hasSimulatedDay = false;
    final dayRows = <Map<String, Object?>>[];

    for (var i = 0; i < limit; i++) {
      final daily = forecast.daily[i];
      if (daily.isSimulated) hasSimulatedDay = true;
      final suitability = SprayAdvisor.evaluateDay(forecast, daily.date);

      dayRows.add(<String, Object?>{
        'date': AgentToolArgs.formatKarachiDate(daily.date),
        'condition': daily.condition.category.name,
        'tempMaxC': double.parse(daily.tempMaxC.toStringAsFixed(1)),
        'tempMinC': double.parse(daily.tempMinC.toStringAsFixed(1)),
        'rainProbPct': daily.precipitationProbabilityMax,
        'precipitationMm':
            double.parse(daily.precipitationSumMm.toStringAsFixed(1)),
        'windMaxKmh': double.parse(daily.windSpeedMaxKmh.toStringAsFixed(1)),
        'sprayLevel': suitability.level.name,
        'sprayReasons':
            suitability.reasons.map((r) => r.name).toList(growable: false),
        'bestWindow': suitability.bestWindow == null
            ? null
            : '${suitability.bestWindow!.startHour.toString().padLeft(2, '0')}:00-${suitability.bestWindow!.endHour.toString().padLeft(2, '0')}:00',
        if (daily.isSimulated) 'isSimulated': true,
      });
    }

    return ToolResult.success(
      data: <String, Object?>{
        'cityId': forecast.cityId,
        'isFromCache': forecast.isFromCache,
        'fetchedAtIso': forecast.fetchedAt.toUtc().toIso8601String(),
        'hasSimulatedDay': hasSimulatedDay,
        'days': dayRows,
      },
      stepSummary: AgentStepSummary(
        toolName: name,
        params: <String, String>{
          'cityId': forecast.cityId,
          'days': '$limit',
        },
      ),
    );
  }
}
