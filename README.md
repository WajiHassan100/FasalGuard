# FasalGuard (Farmer Crop Advisor)

An Android-first Flutter MVP built for smallholder farmers in Pakistan. FasalGuard pairs Material 3 accessibility and Urdu voice-first support with an agentic AI workflow for crop disease diagnosis, weather-aware spray scheduling, mandi price tracking, and agri-input ordering.

## Core Capabilities

- **Agentic Crop Doctor:** Leaf image diagnosis paired with weather checks, safe spray window scheduling, rain auto-rescheduling, and automatic cart preparation with one-tap Cash-on-Delivery approval.
- **Mandi Price Advisor:** Target-price monitoring and rule-based **Sell Now / Hold** guidance with nearby mandi recommendations.
- **Urdu Voice-First Assistant:** Speech-to-text and text-to-speech interaction tailored for Urdu, Roman Urdu, and English users.
- **Agri-Store & Freemium Model:** Marketplace catalog featuring Verified / Sponsored Partner products alongside a Free vs. Pro tier structure.
- **Honest Demo Labeling:** All bundled seed datasets and live evaluator triggers are explicitly marked as demo data in the UI.

## Tech Stack

- **Framework:** Flutter (`3.47.3`) & Dart (`3.13.x`), Android target (`com.fasalguard.app`), Material 3
- **State & Navigation:** `flutter_riverpod`, `go_router`
- **Backend / Auth & AI (M0–M1, M7):** `firebase_core`, `firebase_auth` (anonymous startup sign-in), `firebase_app_check` (Android Debug / Play Integrity), `firebase_ai` (`gemini-3.5-flash-lite` tool-calling agent via Firebase AI Logic with no hardcoded keys); mocked local phone OTP login (`123456`, no SMS sent)
- **Networking & Weather (M3):** `http` calling Open-Meteo `/v1/forecast` (`Asia/Karachi`, no API key/secrets) with 6-hour `SharedPreferences` offline fallback cache
- **Localization & Persistence:** `flutter_localizations`, `intl`, `shared_preferences` (`en`, `ur` RTL, `ur_Latn` Roman Urdu LTR)
- **Bundled Fonts:** Offline `NotoSans` (Latin) and `NotoNaskhArabic` (Urdu) in `assets/fonts/`

## Design System

Visual tokens live centrally in `lib/core/theme/` (`AppColors`, `AppTokens`, `AppTheme`) aligned with `design/mockups/mockups_B_design_system.webp`:

- **Palette:** Emerald Green `#1B5E3A` (primary), Harvest Gold `#E5981A` (sponsored, cautions, highlights), Soil Brown `#7A431D` (warm earth accents), Coral Warning `#D9383A` (errors & rain warnings), Mint `#E8F5E9` (selected chips, safe banners, nav indicator pill), Warm Cream `#FAF7EF` background, and `#2B2118` body text.
- **Surfaces & Controls:** `20dp` rounded white cards (`16dp` padding, hairline border), `56dp` rounded buttons (`PrimaryButton` / `SecondaryButton`), Mint-filled selected chips with checkmarks, Mint/Gold/Coral `StatusBanner`s, and Dark Emerald shell AppBars (`FasalAppBar.shell`) paired with light AppBars (`FasalAppBar.light`) on pushed screens.
- **Typography & Directionality:** Bundled offline `NotoSans` (`en`, `ur_Latn` LTR) and `NotoNaskhArabic` (`ur` RTL), minimum `16sp` body text, and verified layout stability at `1.3x` system font scaling.

## Architecture

```text
lib/
  main.dart, app.dart
  core/
    constants/    Route and storage constants
    data/         LocalizedText, DemoDataPolicy, DataUnavailable, SeedValidator, providers
    l10n/         ARB files, generated localizations, Riverpod locale controller
    router/       GoRouter configuration and onboarding redirects
    services/     Firebase startup and mock latency helpers
    theme/        Material 3 theme, colors, and spacing tokens
  shared/
    widgets/      PrimaryButton, SecondaryButton, AppCard, StatusChip, SponsoredBadge, SectionHeader, DemoDataLabel, StatusBanner, EmptyStateCard, ErrorStateCard, PriceLineChart, AgentActivityTimeline, FasalAppBar, AppShellScaffold, ComingSoonTabScreen
  features/
    onboarding/   Splash, language selection, and onboarding state machine
    auth/         Mock phone login, 6-box OTP input, and local session storage
    profile/      Farm profile setup, Pakistan cities reference data, and crops
    crops/        Curated crop seed models and CropRepository
    diseases/     Closed-set disease catalog, unverified demo treatments, repositories
    store/        Demo Agri-Store browsing, search, filters, featured partners, product detail
    cart/         Persisted demo cart, StoreRules (Rs. 150 / free >= 5,000), CartService agent facade
    orders/       Cash-on-Delivery price snapshots, simulated tracking stepper, order history
    mandi/        Deterministic demo mandi rates, nearest grain markets (Haversine), PriceTrend, rule-based SellAdvisor, PriceAlerts + evaluator, DemoEventController, Screens 10–11
    weather/      Open-Meteo live forecast, WMO mapping, 6h cache, rule-based SprayAdvisor, DemoWeatherController & effective forecast
    scheduler/    SprayTask persistence, DosagePlanner, SpraySchedulerService (auto-reschedule), 20-entry event log, Screen 8
    agent/        AgentModel interface, FirebaseGeminiModel (firebase_ai), 10 tools + safety registry, AgentRunner loop, NumberGuard, SystemInstructionBuilder, AgentSessionNotifier, debug /debug/agent console
    crop_doctor/  Closed-label FirebaseDiagnosisModel, DiagnosisService, LocalScanRepository, ScanQuotaStore, PlanVerifier & TreatmentPlanOrchestrator, Screens 6–7 (/crop-doctor & /crop-doctor/result/:scanId)
    home/         Home Dashboard (Screen 5) with weather hero, 5-day strip, scan-derived crop status cards, rain + price + reschedule alerts, quick actions, and debug /debug/data & /debug/agent
```

## How to Run Locally

1. Ensure the Flutter SDK (`3.47.3+`) and Android SDK are installed (`flutter doctor`).
2. Place your Firebase Android configuration file at `android/app/google-services.json` (this file is git-ignored and never committed).
3. Fetch packages and generate localization files:
   ```bash
   flutter pub get
   flutter gen-l10n
   ```
4. Analyze, test, and run on a connected Android device:
   ```bash
   flutter analyze
   flutter test
   flutter run
   ```
   - **Demo Login:** Enter any Pakistani mobile number (`3XXXXXXXXX` or `03XXXXXXXXX`) and use demo code `123456` (no SMS is sent). Use **Reset onboarding** in debug mode to replay the first-launch flow.

### Firebase App Check Setup (Debug vs. Sideloaded Release)

- **Debug builds (`kDebugMode`):** `firebase_startup_service.dart` activates `AndroidDebugProvider`. On first launch, check `adb logcat` for `DebugAppCheckProvider` and register the printed device UUID under **Firebase Console → App Check → Apps → Manage debug tokens** (never commit tokens to source control).
- **Release builds:** `AndroidPlayIntegrityProvider` is activated. Google Play distribution, Play Console linking, and your signing SHA-256 fingerprint are required for Play Integrity tokens to pass verification.
- **Sideloaded Release APKs (installed outside Google Play):** Play Integrity does not verify APKs sideloaded directly (`adb install` / file transfer) as Play-distributed builds. Keep App Check **Unenforced** on the **Firebase AI Logic** API in Firebase Console while testing sideloaded release APKs; enable **Enforce** only for builds delivered via Google Play (including Internal Testing tracks).

## Module Roadmap

- [x] **M0 — Foundation:** Git & gitignore, Android setup (`com.fasalguard.app`), Firebase anonymous auth, Riverpod & GoRouter, Material 3 theme + offline fonts, 3-language l10n (`en` / `ur` / `ur_Latn`), shared UI widgets, foundation check screen.
- [x] **M1 — Onboarding & Auth:** Splash, language selector, mocked phone + 6-box OTP login, farm profile setup (screens 1–4), router redirects, temporary home greeting & debug reset, unit/widget tests.
- [x] **M2 — Data Layer & Seed Data:** Curated JSON seed assets (`crops`, `diseases`, `treatments`, `products`, `mandi_seed`), `SeedValidator`, `DemoDataPolicy` & `DataUnavailable`, repository interfaces & local cached implementations, deterministic mandi generator + `DemoEventController`, `/debug/data` screen, and 17 new unit/seed tests.
- [x] **M3 — Weather & Home:** `INTERNET` manifest fix, live Open-Meteo 7-day forecast + 6h offline cache, WMO mapping, rule-based `SprayAdvisor` + `rainAlerts`, 5-tab `NavigationBar` shell with voice mic FAB, Home Dashboard (Screen 5), and 20 new unit/widget tests.
- [x] **M4 — Agri-Store & Cart:** Demo Agri-Storefront (Screen 12) with Urdu/Latin search, category & my-crops filters, sorting, featured partners row, product detail, persisted Cart + `CartService` approval facade, Cash-on-Delivery checkout & simulated Order Tracking/History (Screen 13), and 15 new unit/widget tests.
- [x] **R1 — Visual Restyle:** Restyled Material 3 design system (`#1B5E3A` Emerald, `#E5981A` Harvest Gold, `#7A431D` Soil Brown, `#D9383A` Coral Warning, `#E8F5E9` Mint), shared `FasalAppBar`, `StatusBanner`, `SecondaryButton`, and `EmptyStateCard`/`ErrorStateCard`, restyled screens M0–M4 aligned with approved mockups, and 3-language `1.3x` text-scale smoke tests.
- [x] **M5 — Mandi & Sell Advisor:** Demo mandi markets (`mandi_markets.json`), Haversine nearest-mandi lookup, `PriceLineChart` (`CustomPaint` 7d/30d + scrub), deterministic `PriceTrend` & rule-based `SellAdvisor` (`SELL NOW` / `HOLD` / `NO CONCLUSION`), persisted `PriceAlert`s + `PriceAlertEvaluator`, in-memory `Simulate Price Hit` demo controls, triggered price alerts on Home, Screens 10–11, and 17 new unit/widget tests.
- [x] **M6 — Smart Spray Scheduler:** `SprayTask` persistence, `DosagePlanner` farm-size calculator, rule-based `SpraySchedulerService` (auto-reschedule on AVOID, 3-move cap, idempotency), 20-entry `RescheduleEvent` log, `DemoWeatherController` & `effectiveWeatherForecastProvider`, Screen 8 week calendar & bottom sheets (`/scheduler`), Home reschedule alerts, and 10 new unit/widget tests.
- [x] **M7 — Agent Core:** Gemini tool-calling agent via Firebase AI Logic (`firebase_ai`, `gemini-3.5-flash-lite`), `AgentModel` / `FirebaseGeminiModel` with thought-signature preservation, `firebase_app_check` wiring, 10 strictly validated read & side-effect tools (zero order/payment tools), `AgentRunner` loop (`maxToolRounds = 6`, timeouts, loop breaker, retries, cancellation, multimodal ready), `NumberGuard` grounding check, `SystemInstructionBuilder`, `AgentSessionNotifier`, shared `AgentActivityTimeline` widget, debug-only `/debug/agent` console, and 24 new unit/widget tests.
- [x] **M8 — Crop Doctor:** Closed-set Gemini leaf diagnosis (`DiagnosisModel` + `DiagnosisService`), local photo/scan repository (30-cap) & Asia/Karachi monthly `ScanQuota`, idempotent `add_to_cart`, `PlanVerifier` & `TreatmentPlanOrchestrator` (corrective round + manual fallback actions), Screens 6–7 (`/crop-doctor` & `/crop-doctor/result/:scanId`), Home crop health status integration, and 16 new unit/widget tests.
- **M9 — Voice Assistant:** Urdu voice-first conversational hub (screen 9).
- **M10 — Proactive Alerts & Demo Triggers:** Rain and price-hit simulation controls.
- **M11 — Profile & Premium:** Farm profile and Free vs. Pro subscription plan UI (screen 14).
- **M12 — Polish & Release:** End-to-end verification on physical Android device and release readiness.
