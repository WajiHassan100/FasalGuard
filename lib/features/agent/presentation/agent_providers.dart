import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../../../core/data/catalog_origin_provider.dart';
import '../../../core/data/data_providers.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../mandi/domain/price_alert_evaluator.dart';
import '../../profile/presentation/farm_profile_provider.dart';
import '../../scheduler/domain/spray_scheduler_service.dart';
import '../../weather/domain/demo_weather_controller.dart';
import '../../weather/domain/weather_forecast.dart';
import '../../weather/presentation/weather_providers.dart';
import '../data/firebase_gemini_model.dart';
import '../data/tools/add_to_cart_tool.dart';
import '../data/tools/check_spray_suitability_tool.dart';
import '../data/tools/create_price_alert_tool.dart';
import '../data/tools/get_farm_profile_tool.dart';
import '../data/tools/get_mandi_price_tool.dart';
import '../data/tools/get_sell_advice_tool.dart';
import '../data/tools/get_treatment_tool.dart';
import '../data/tools/get_weather_forecast_tool.dart';
import '../data/tools/list_products_tool.dart';
import '../data/tools/schedule_spray_tool.dart';
import '../domain/agent_model.dart';
import '../domain/agent_runner.dart';
import '../domain/agent_tool.dart';
import '../domain/agent_tool_registry.dart';

/// Injectable clock for agent runner & timestamps.
final agentNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// HTTP client dedicated to Gemini calls with bounded connect and keep-alive
/// timeouts so idle mobile NAT connections never hang across turns.
final agentHttpClientProvider = Provider<http.Client>((ref) {
  final inner = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10)
    ..idleTimeout = const Duration(seconds: 3);
  final client = IOClient(inner);
  ref.onDispose(client.close);
  return client;
});

/// LLM backend adapter used by [AgentRunner]; overridable with `FakeAgentModel` in tests.
final agentModelProvider = Provider<AgentModel>((ref) {
  return FirebaseGeminiModel(
    httpClient: ref.watch(agentHttpClientProvider),
  );
});

/// Registry of all 10 FasalGuard agent tools wired to existing app services.
final agentToolRegistryProvider = Provider<AgentToolRegistry>((ref) {
  Future<WeatherForecast> readEffectiveForecast() async {
    final current = ref.read(effectiveWeatherForecastProvider);
    if (current.asData?.value case final loaded?) {
      return loaded;
    }
    final live = await ref.read(weatherForecastProvider.future);
    final simDate = ref.read(demoWeatherControllerProvider).simulatedRainDate;
    return overlayRainSimulation(live, simDate);
  }

  final cropRepo = ref.watch(cropRepositoryProvider);
  final diseaseRepo = ref.watch(diseaseRepositoryProvider);
  final treatmentRepo = ref.watch(treatmentRepositoryProvider);
  final productRepo = ref.watch(productRepositoryProvider);
  final mandiRepo = ref.watch(mandiRepositoryProvider);

  return AgentToolRegistry(
    tools: <AgentTool>[
      GetFarmProfileTool(
        readFarmProfile: () => ref.read(farmProfileProvider),
        cropRepository: cropRepo,
      ),
      GetWeatherForecastTool(readForecast: readEffectiveForecast),
      CheckSpraySuitabilityTool(readForecast: readEffectiveForecast),
      GetTreatmentTool(
        diseaseRepository: diseaseRepo,
        treatmentRepository: treatmentRepo,
        readFarmProfile: () => ref.read(farmProfileProvider),
      ),
      ListProductsTool(
        productRepository: productRepo,
        cropRepository: cropRepo,
        diseaseRepository: diseaseRepo,
        readCatalogOrigin: () {
          final originState = ref.read(catalogOriginProvider);
          return originState.products ?? originState.overall;
        },
      ),
      ScheduleSprayTool(
        spraySchedulerService: ref.watch(spraySchedulerServiceProvider),
        cropRepository: cropRepo,
        diseaseRepository: diseaseRepo,
        productRepository: productRepo,
        readForecast: readEffectiveForecast,
      ),
      AddToCartTool(
        cartService: ref.watch(cartServiceProvider),
        readCartItems: () => ref.read(cartProvider),
        productRepository: productRepo,
        diseaseRepository: diseaseRepo,
      ),
      GetMandiPriceTool(
        mandiRepository: mandiRepo,
        cropRepository: cropRepo,
        readFarmProfile: () => ref.read(farmProfileProvider),
      ),
      GetSellAdviceTool(
        mandiRepository: mandiRepo,
        cropRepository: cropRepo,
        readFarmProfile: () => ref.read(farmProfileProvider),
        readPriceAlerts: () => ref.read(priceAlertsProvider),
      ),
      CreatePriceAlertTool(
        cropRepository: cropRepo,
        mandiRepository: mandiRepo,
        readFarmProfile: () => ref.read(farmProfileProvider),
        createAlert: ({
          required cropId,
          required cityId,
          required targetPrice,
          required currentPrice,
          now,
        }) =>
            ref.read(priceAlertsProvider.notifier).createAlert(
                  cropId: cropId,
                  cityId: cityId,
                  targetPrice: targetPrice,
                  currentPrice: currentPrice,
                  now: now,
                ),
        evaluateAlerts: ([now]) =>
            ref.read(priceAlertEvaluatorProvider).evaluateAll(now),
      ),
    ],
  );
});

/// Configured tool-calling [AgentRunner] bound to active model & tool registry.
final agentRunnerProvider = Provider<AgentRunner>((ref) {
  final runner = AgentRunner(
    model: ref.watch(agentModelProvider),
    registry: ref.watch(agentToolRegistryProvider),
    now: ref.watch(agentNowProvider),
  );
  ref.onDispose(runner.cancel);
  return runner;
});
