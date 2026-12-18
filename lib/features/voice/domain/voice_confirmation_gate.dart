import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/data/data_unavailable.dart';
import '../../../core/data/localized_text.dart';
import '../../agent/domain/agent_events.dart';
import '../../agent/domain/agent_model.dart';
import '../../agent/domain/agent_tool.dart';
import '../../agent/domain/agent_tool_registry.dart';
import '../../crops/domain/crop.dart';
import '../../crops/domain/crop_repository.dart';
import '../../diseases/domain/disease_repository.dart';
import '../../mandi/domain/mandi_repository.dart';
import '../../mandi/domain/price_alert.dart';
import '../../profile/domain/farm_profile.dart';
import '../../profile/domain/pakistan_cities.dart';
import '../../scheduler/domain/spray_scheduler_service.dart';
import '../../store/domain/product_repository.dart';
import '../../weather/domain/karachi_time.dart';
import '../../weather/domain/spray_advisor.dart';
import '../../weather/domain/weather_forecast.dart';
import '../../weather/domain/weather_unavailable.dart';

/// Current user-decision state of a voice confirmation request.
enum VoiceConfirmationStatus {
  pending,
  confirmed,
  cancelled,
  failed,
}

/// Which plan-changing capability requires explicit on-screen approval.
enum VoiceConfirmationKind {
  createPriceAlert,
  scheduleSpray,
}

/// Captured pending tool invocation paused for farmer confirmation in voice mode.
@immutable
class VoiceConfirmationRequest {
  const VoiceConfirmationRequest({
    required this.id,
    required this.kind,
    required this.toolName,
    required this.rawArgs,
    required this.cropId,
    this.cropNames,
    this.cityId,
    this.cityNames,
    this.targetPrice,
    this.currentPrice,
    this.diseaseId,
    this.diseaseNames,
    this.scheduledDate,
    this.windowHours,
    this.isSafe,
    this.status = VoiceConfirmationStatus.pending,
    this.errorMessage,
  });

  final String id;
  final VoiceConfirmationKind kind;
  final String toolName;
  final Map<String, Object?> rawArgs;
  final String cropId;
  final LocalizedText? cropNames;

  // Price alert fields
  final String? cityId;
  final LocalizedText? cityNames;
  final int? targetPrice;
  final int? currentPrice;

  // Spray scheduling fields
  final String? diseaseId;
  final LocalizedText? diseaseNames;
  final String? scheduledDate;
  final String? windowHours;
  final bool? isSafe;

  final VoiceConfirmationStatus status;
  final String? errorMessage;

  VoiceConfirmationRequest copyWith({
    VoiceConfirmationStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VoiceConfirmationRequest(
      id: id,
      kind: kind,
      toolName: toolName,
      rawArgs: rawArgs,
      cropId: cropId,
      cropNames: cropNames,
      cityId: cityId,
      cityNames: cityNames,
      targetPrice: targetPrice,
      currentPrice: currentPrice,
      diseaseId: diseaseId,
      diseaseNames: diseaseNames,
      scheduledDate: scheduledDate,
      windowHours: windowHours,
      isSafe: isSafe,
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Real tool execution output returned once a farmer taps Confirm.
@immutable
class VoiceConfirmationExecution {
  const VoiceConfirmationExecution({
    required this.request,
    required this.toolResult,
    required this.step,
  });

  final VoiceConfirmationRequest request;
  final ToolResult toolResult;
  final AgentStep step;
}

/// Intercepts money/plan-changing tools (`create_price_alert`, `schedule_spray`)
/// during voice-origin turns so they never mutate state until explicitly confirmed.
class VoiceConfirmationGate {
  VoiceConfirmationGate({
    required this.baseRegistry,
    required this.cropRepository,
    required this.diseaseRepository,
    required this.productRepository,
    required this.mandiRepository,
    required this.readForecast,
    required this.readFarmProfile,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Plan-changing tool names gated in voice mode (`add_to_cart` stays ungated).
  static const Set<String> gatedToolNames = <String>{
    'create_price_alert',
    'schedule_spray',
  };

  static const String needsUserConfirmationCode = 'needsUserConfirmation';

  final AgentToolRegistry baseRegistry;
  final CropRepository cropRepository;
  final DiseaseRepository diseaseRepository;
  final ProductRepository productRepository;
  final MandiRepository mandiRepository;
  final Future<WeatherForecast> Function() readForecast;
  final FarmProfile? Function() readFarmProfile;
  final DateTime Function() _now;

  int _sequence = 0;

  /// Wraps [baseRegistry] so voice turns pause on gated tools while typed turns pass straight through.
  AgentToolRegistry wrapRegistry({
    void Function(VoiceConfirmationRequest request)? onPendingRequest,
  }) {
    final wrappedTools = baseRegistry.tools
        .map(
          (tool) => gatedToolNames.contains(tool.name)
              ? _GatedVoiceTool(
                  inner: tool,
                  gate: this,
                  onPendingRequest: onPendingRequest,
                )
              : tool,
        )
        .toList(growable: false);

    return AgentToolRegistry(tools: wrappedTools);
  }

  /// Executes the original tool through [baseRegistry] after explicit farmer confirmation.
  Future<VoiceConfirmationExecution> confirm(
    VoiceConfirmationRequest request, {
    required String localeCode,
  }) async {
    final start = _now();
    final toolContext = ToolExecutionContext(
      localeCode: localeCode,
      now: _now,
      inputMode: AgentInputMode.text,
    );

    final result = await baseRegistry.execute(
      request.toolName,
      request.rawArgs,
      toolContext,
    );
    final finish = _now();
    final elapsedMs = finish.difference(start).inMilliseconds;

    final step = AgentStep(
      id: 'confirm_${request.id}_${finish.microsecondsSinceEpoch}',
      toolName: request.toolName,
      params: result.stepSummary.params,
      status: result.ok ? AgentStepStatus.done : AgentStepStatus.failed,
      sideEffect: true,
      startedAt: start,
      finishedAt: finish,
      errorCode: result.errorCode,
      elapsedMs: elapsedMs,
      doneByUser: true,
    );

    final updatedReq = request.copyWith(
      status: result.ok
          ? VoiceConfirmationStatus.confirmed
          : VoiceConfirmationStatus.failed,
      errorMessage: result.ok ? null : result.errorMessageForModel,
      clearError: result.ok,
    );

    return VoiceConfirmationExecution(
      request: updatedReq,
      toolResult: result,
      step: step,
    );
  }

  /// Marks [request] cancelled without calling the underlying side-effect tool.
  VoiceConfirmationRequest cancel(VoiceConfirmationRequest request) {
    return request.copyWith(
      status: VoiceConfirmationStatus.cancelled,
      clearError: true,
    );
  }

  Future<ToolResult> _intercept({
    required AgentTool inner,
    required Map<String, Object?> args,
    required ToolExecutionContext context,
    void Function(VoiceConfirmationRequest request)? onPendingRequest,
  }) async {
    if (inner.name == 'create_price_alert') {
      return _preparePriceAlert(args, context, onPendingRequest);
    }
    if (inner.name == 'schedule_spray') {
      return _prepareScheduleSpray(args, context, onPendingRequest);
    }
    return inner.execute(args, context);
  }

  Future<ToolResult> _preparePriceAlert(
    Map<String, Object?> args,
    ToolExecutionContext context,
    void Function(VoiceConfirmationRequest request)? onPendingRequest,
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
        stepSummary: const AgentStepSummary(
          toolName: 'create_price_alert',
          sideEffect: false,
        ),
      );
    }

    if (targetPrice <= 0) {
      return ToolResult.failure(
        errorCode: 'invalidTargetPrice',
        errorMessageForModel: 'targetPrice must be a positive integer in PKR.',
        stepSummary: AgentStepSummary(
          toolName: 'create_price_alert',
          sideEffect: false,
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
          toolName: 'create_price_alert',
          sideEffect: false,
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
          toolName: 'create_price_alert',
          sideEffect: false,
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
      final (minAllowed, maxAllowed) = PriceAlertValidator.allowedTargetRange(
        rate.pricePerMaund,
      );
      if (targetPrice < minAllowed || targetPrice > maxAllowed) {
        return ToolResult.failure(
          errorCode: 'targetPriceOutOfRange',
          errorMessageForModel:
              'Target $targetPrice rupees is outside the allowed range ($minAllowed to $maxAllowed rupees) for current rate ${rate.pricePerMaund} rupees. Ask the farmer for a target inside that range.',
          stepSummary: AgentStepSummary(
            toolName: 'create_price_alert',
            sideEffect: false,
            params: <String, String>{
              'cropId': crop.id,
              'cityId': city.id,
              'targetPrice': '$targetPrice',
            },
          ),
        );
      }

      _sequence += 1;
      final reqId = 'vconf_${nowTime.microsecondsSinceEpoch}_$_sequence';
      final normalizedArgs = Map<String, Object?>.unmodifiable(<String, Object?>{
        'cropId': crop.id,
        'targetPrice': targetPrice,
        'cityId': city.id,
      });

      final cityNames = LocalizedText(
        en: city.nameEn,
        ur: city.nameUr,
        urLatn: city.nameRomanUr,
      );
      final req = VoiceConfirmationRequest(
        id: reqId,
        kind: VoiceConfirmationKind.createPriceAlert,
        toolName: 'create_price_alert',
        rawArgs: normalizedArgs,
        cropId: crop.id,
        cropNames: crop.names,
        cityId: city.id,
        cityNames: cityNames,
        targetPrice: targetPrice,
        currentPrice: rate.pricePerMaund,
      );
      onPendingRequest?.call(req);

      final data = <String, Object?>{
        'confirmationId': reqId,
        'toolName': 'create_price_alert',
        'cropId': crop.id,
        'cropName': context.resolveLocalized(crop.names),
        'cityId': city.id,
        'cityName': context.resolveCityName(city),
        'targetPricePerMaund': targetPrice,
        'currentPricePerMaund': rate.pricePerMaund,
      };
      return ToolResult.failure(
        errorCode: needsUserConfirmationCode,
        errorMessageForModel:
            'Voice confirmation required before saving price alert: ${jsonEncode(data)}. Tell the farmer the exact prepared details and ask them to tap Confirm or Cancel on screen. Do NOT say it is created yet.',
        data: data,
        stepSummary: AgentStepSummary(
          toolName: 'create_price_alert',
          sideEffect: false,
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
        errorMessageForModel:
            'Cannot create price alert because no mandi price is recorded (${e.reason}).',
        stepSummary: AgentStepSummary(
          toolName: 'create_price_alert',
          sideEffect: false,
          params: <String, String>{'cropId': cropId, 'cityId': city.id},
        ),
      );
    }
  }

  Future<ToolResult> _prepareScheduleSpray(
    Map<String, Object?> args,
    ToolExecutionContext context,
    void Function(VoiceConfirmationRequest request)? onPendingRequest,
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
        stepSummary: const AgentStepSummary(
          toolName: 'schedule_spray',
          sideEffect: false,
        ),
      );
    }

    final Crop crop;
    try {
      crop = await cropRepository.getById(cropId);
    } on DataUnavailable {
      return ToolResult.failure(
        errorCode: 'unknownCrop',
        errorMessageForModel: 'Unknown cropId "$cropId".',
        stepSummary: const AgentStepSummary(
          toolName: 'schedule_spray',
          sideEffect: false,
        ),
      );
    }

    LocalizedText? diseaseNames;
    if (diseaseId != null) {
      try {
        final disease = await diseaseRepository.getById(diseaseId);
        if (disease.cropId != crop.id) {
          return ToolResult.failure(
            errorCode: 'diseaseCropMismatch',
            errorMessageForModel:
                'Disease "$diseaseId" belongs to crop "${disease.cropId}", not "${crop.id}".',
            stepSummary: AgentStepSummary(
              toolName: 'schedule_spray',
              sideEffect: false,
              params: <String, String>{'cropId': crop.id, 'diseaseId': diseaseId},
            ),
          );
        }
        diseaseNames = disease.names;
      } on DataUnavailable {
        return ToolResult.failure(
          errorCode: 'unknownDisease',
          errorMessageForModel: 'Unknown diseaseId "$diseaseId".',
          stepSummary: AgentStepSummary(
            toolName: 'schedule_spray',
            sideEffect: false,
            params: <String, String>{'cropId': crop.id},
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
            toolName: 'schedule_spray',
            sideEffect: false,
            params: <String, String>{'cropId': crop.id},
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
            'Weather forecast is unavailable (${e.reason.name}); cannot check a safe spray day.',
        stepSummary: AgentStepSummary(
          toolName: 'schedule_spray',
          sideEffect: false,
          params: <String, String>{'cropId': crop.id},
        ),
      );
    }

    if (forecast.daily.isEmpty) {
      return ToolResult.failure(
        errorCode: 'weatherUnavailable',
        errorMessageForModel: 'No daily forecast days are available.',
        stepSummary: AgentStepSummary(
          toolName: 'schedule_spray',
          sideEffect: false,
          params: <String, String>{'cropId': crop.id},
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
            toolName: 'schedule_spray',
            sideEffect: false,
            params: <String, String>{'cropId': crop.id},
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
            toolName: 'schedule_spray',
            sideEffect: false,
            params: <String, String>{'cropId': crop.id},
          ),
        );
      }
    }

    final nowTime = context.now();
    final todayDay = KarachiTime.karachiDay(nowTime);
    final firstForecastDay = KarachiTime.karachiDay(forecast.daily.first.date);
    final minAllowedDay =
        todayDay.isAfter(firstForecastDay) ? todayDay : firstForecastDay;
    final requestedStart = parsedFromDate != null
        ? (KarachiTime.karachiDay(parsedFromDate).isBefore(minAllowedDay)
              ? minAllowedDay
              : KarachiTime.karachiDay(parsedFromDate))
        : minAllowedDay;

    final candidates = SpraySchedulerService.suggestSafeDaysInForecast(
      forecast: forecast,
      fromDate: requestedStart,
    );
    DaySuitability? safeCandidate;
    for (final day in candidates) {
      if (day.suitability.level == SpraySuitabilityLevel.good) {
        safeCandidate = day;
        break;
      }
    }

    final chosenDay = safeCandidate?.date ?? requestedStart;
    final chosenWindow = safeCandidate?.suitability.bestWindow;
    final windowHours =
        (chosenWindow == null || chosenWindow.isMorning)
            ? '06:00-10:00'
            : '16:00-19:00';
    final scheduledDateStr = AgentToolArgs.formatKarachiDate(chosenDay);
    final isSafe = safeCandidate != null;

    _sequence += 1;
    final reqId = 'vconf_${nowTime.microsecondsSinceEpoch}_$_sequence';
    final normalizedArgs = Map<String, Object?>.unmodifiable(<String, Object?>{
      'cropId': crop.id,
      'diseaseId': ?diseaseId,
      'productId': ?productId,
      'fromDate': ?fromDateRaw,
      'reason': reason,
    });

    final req = VoiceConfirmationRequest(
      id: reqId,
      kind: VoiceConfirmationKind.scheduleSpray,
      toolName: 'schedule_spray',
      rawArgs: normalizedArgs,
      cropId: crop.id,
      cropNames: crop.names,
      diseaseId: diseaseId,
      diseaseNames: diseaseNames,
      scheduledDate: scheduledDateStr,
      windowHours: windowHours,
      isSafe: isSafe,
    );
    onPendingRequest?.call(req);

    final data = <String, Object?>{
      'confirmationId': reqId,
      'toolName': 'schedule_spray',
      'cropId': crop.id,
      'cropName': context.resolveLocalized(crop.names),
      'diseaseId': ?diseaseId,
      if (diseaseNames != null)
        'diseaseName': context.resolveLocalized(diseaseNames),
      'scheduledDate': scheduledDateStr,
      'windowHours': windowHours,
      'isSafe': isSafe,
    };
    return ToolResult.failure(
      errorCode: needsUserConfirmationCode,
      errorMessageForModel:
          'Voice confirmation required before saving spray task: ${jsonEncode(data)}. Tell the farmer the proposed crop, disease (if any), and date, and ask them to tap Confirm or Cancel on screen. Do NOT say it is scheduled yet.',
      data: data,
      stepSummary: AgentStepSummary(
        toolName: 'schedule_spray',
        sideEffect: false,
        params: <String, String>{
          'cropId': crop.id,
          'date': scheduledDateStr,
        },
      ),
    );
  }
}

class _GatedVoiceTool extends AgentTool {
  _GatedVoiceTool({
    required this.inner,
    required this.gate,
    this.onPendingRequest,
  });

  final AgentTool inner;
  final VoiceConfirmationGate gate;
  final void Function(VoiceConfirmationRequest request)? onPendingRequest;

  @override
  String get name => inner.name;

  @override
  String get description => inner.description;

  @override
  Map<String, AgentParamSchema> get parameters => inner.parameters;

  @override
  List<String> get requiredParameters => inner.requiredParameters;

  @override
  bool get sideEffect => inner.sideEffect;

  @override
  Future<ToolResult> execute(
    Map<String, Object?> args,
    ToolExecutionContext context,
  ) {
    if (context.inputMode != AgentInputMode.voice) {
      return inner.execute(args, context);
    }
    return gate._intercept(
      inner: inner,
      args: args,
      context: context,
      onPendingRequest: onPendingRequest,
    );
  }
}
