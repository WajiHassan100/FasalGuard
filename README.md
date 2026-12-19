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
- **Backend / Auth & AI (M0–M1, M7, L1a–L1b, A1):** `firebase_core`, `firebase_auth` (anonymous startup sign-in + Google linking/switching via `google_sign_in`), `cloud_firestore` (owner-scoped per-UID user data + live catalog & mandi prices with 100 MB offline cache), `firebase_app_check` (Android Debug / Play Integrity), `firebase_ai` (`gemini-3.5-flash-lite` tool-calling agent via Firebase AI Logic with no hardcoded keys); mocked local phone OTP login (`123456`, no SMS sent)
- **Networking & Weather (M3):** `http` calling Open-Meteo `/v1/forecast` (`Asia/Karachi`, no API key/secrets) with 6-hour `SharedPreferences` offline fallback cache
- **Voice Capture & Speech (M9):** `record` (`AudioEncoder.wav`, 16 kHz mono PCM16 with custom pause-tolerant `SilenceDetector`) + `flutter_tts` (system Text-to-Speech with honest Urdu voice pack detection via `RECORD_AUDIO` and `TTS_SERVICE` manifest entries)
- **Proactive Alerts & Notifications (M10):** `flutter_local_notifications`, `timezone` (fixed `Asia/Karachi`), and `workmanager` (periodic ~6h network-connected check) with `inexactAllowWhileIdle` scheduling, `POST_NOTIFICATIONS` + `RECEIVE_BOOT_COMPLETED` (no exact-alarm permissions), and ColorOS battery guidance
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
    data/         LocalizedText, DemoDataPolicy, DataUnavailable, SeedValidator, FirestorePaths, FirestoreSyncHelper, LocalToCloudMigrator, CloudSyncController, providers
    l10n/         ARB files, generated localizations, Riverpod locale controller
    router/       GoRouter configuration and onboarding redirects (including first-launch anonymous sign-in gate)
    services/     Firebase startup and mock latency helpers
    theme/        Material 3 theme, colors, and spacing tokens
  shared/
    widgets/      PrimaryButton, SecondaryButton, AppCard, StatusChip, SponsoredBadge, SectionHeader, DemoDataLabel, DataOriginBadge, TreatmentVerificationBanner, StatusBanner, EmptyStateCard, ErrorStateCard, PriceLineChart, AgentActivityTimeline, FasalAppBar, AppShellScaffold, ComingSoonTabScreen
  features/
    onboarding/   Splash (with offline sign-in gate), language selection, and onboarding state machine
    account/      Account & Cloud Backup screen (/account), 7-day Home banner state, and session data summary
    auth/         Mock phone login, 6-box OTP input, local session storage, and Google account linking/switching
    profile/      Farm profile setup & editing (FirestoreProfileRepository + SharedPreferences backup), Free vs Pro comparison + per-account Demo Pro toggle, Profile tab (Screen 14), About Data (/about-data), Pakistan cities reference data, and crops
    crops/        Curated crop seed models and CropRepository
    diseases/     Closed-set disease catalog, Firestore/demo treatments with expert verification, repositories
    store/        Agri-Store browsing (FirestoreProductRepository + DataOrigin), search, filters, featured partners, product detail
    cart/         Persisted cart (FirestoreCartRepository), StoreRules (Rs. 150 / free >= 5,000), CartService agent facade
    orders/       Cash-on-Delivery price snapshots (FirestoreOrderRepository), simulated tracking stepper, order history
    mandi/        Firestore mandi rates (prefixed doc-ID queries), gap-tolerant PriceTrend, stale-aware SellAdvisor, nearest markets, PriceAlerts & evaluator, DemoEventController, Screens 10–11
    weather/      Open-Meteo live forecast, WMO mapping, 6h cache, rule-based SprayAdvisor, DemoWeatherController & effective forecast
    scheduler/    SprayTask persistence (FirestoreSprayScheduleRepository), DosagePlanner, SpraySchedulerService (auto-reschedule), 20-entry event log, Screen 8
    agent/        AgentModel interface, FirebaseGeminiModel (firebase_ai), 10 tools + safety registry, AgentRunner loop, NumberGuard, SystemInstructionBuilder, AgentSessionNotifier, debug /debug/agent console
    crop_doctor/  Closed-label FirebaseDiagnosisModel, DiagnosisService, FirestoreScanRepository (metadata-only, 30-cap) + local photos, FirestoreScanQuotaStore, PlanVerifier & TreatmentPlanOrchestrator, Screens 6–7 (/crop-doctor & /crop-doctor/result/:scanId)
    voice/        Pause-tolerant VoiceRecorder (record 16 kHz WAV) & SilenceDetector, GeminiTranscriber, VoiceConfirmationGate (create_price_alert & schedule_spray approval), SystemTtsOutput (flutter_tts + Urdu check), VoiceController & Screen 9 (/voice)
    admin/        Owner-gated AdminRepository / FirestoreAdminService, isAdminProvider, /admin console (mandi entry, backfill-all, bulk paste, catalog seed, treatment verification, and admin-only Demo controls)
    notifications/ LocalNotificationsService (flutter_local_notifications + Asia/Karachi timezone), ReminderPlanner & ReminderSyncService, AlertNotificationService & coordinator, per-UID NotificationInboxRepository (50-item inbox, 200-key dedupe), /notifications center & settings sheet, and BackgroundAlertWorker (WorkManager)
    home/         Home Dashboard (Screen 5) with weather hero, 5-day strip, scan-derived crop status cards, rain + price + reschedule alerts, quick actions, Admin tile (admins only), and debug /debug/data (with Cloud Sync & Admin status) & /debug/agent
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

### Cloud Firestore Sync, Security Rules & Known Limitations

- **Per-UID Cloud Data Model (`users/{uid}`):**
  - Root `users/{uid}` stores `profile` (`fullName`, `cityId`, `landAcres`, `crops[]`, `createdAt`, `updatedAt`, `schemaVersion: 1`) and a server-only `plan` (`"free"` default or `"pro"`, never writable by client apps).
  - User subcollections store `sprayTasks/{taskId}`, `rescheduleEvents/{eventId}` (bounded to 20 entries), `priceAlerts/{alertId}`, `cartItems/{productId}`, `orders/{orderId}`, `scans/{scanId}` (metadata only, capped at 30), and `meta/scanQuota` (`month` in `YYYY-MM` `Asia/Karachi`, `used` integer strictly incremented `+1` up to `5` on the free tier).
- **Offline-First Behavior & One-Time Migration:**
  - First launch requires network once for anonymous Firebase Auth (`SplashScreen` displays a localized retry gate until signed in). Subsequent launches reuse the cached Firebase user and work offline via Firestore persistence (`100 MB` cache).
  - All Firestore mutations update in-memory state optimistically without awaiting server acknowledgements so offline usage never blocks the UI.
  - On first sign-in per UID, `LocalToCloudMigrator` safely uploads existing `SharedPreferences` user records once (under `450` ops/batch) while keeping the local copy intact and tagging `migrated_to_cloud_v1_<uid>`.
- **Deploying Security Rules & Indexes (`firestore.rules`, `firestore.indexes.json`, `firebase.json`):**
  - Paste the contents of [`firestore.rules`](firestore.rules) into **Firebase Console → Firestore Database → Rules** and click **Publish**, or deploy with Firebase CLI (`firebase deploy --only firestore`). All queries sort in Dart so no composite indexes are required (`firestore.indexes.json` is intentionally empty).
- **Known Limitations (L1a / A1):**
  - Anonymous Firebase Auth preserves the same `uid` across restarts; **reinstalling the app or clearing app data generates a new anonymous `uid` unless linked with Google** on `/account` (linking keeps the same `uid`, and signing in with Google after a reinstall restores access to the saved cloud `uid` and `admins/{uid}` allowlist).
  - Leaf scan **photos remain local** in the app documents directory (`scans/<id>.jpg`) and are never uploaded to Cloud Storage; `scans/{scanId}` omits `photoPath`, so if a photo file is missing on another install/device, Crop Doctor displays a safe placeholder instead of failing.
  - Demo phone OTP login stays local only; phone numbers are never written to Firestore (`orders` persist only masked phone digits alongside owner-scoped delivery address).

### Live Catalogue, Mandi Prices & Admin Workflow (L1b)

- **Shared Live Collections & Honesty Model:**
  - `catalog_products/{productId}`, `catalog_diseases/{diseaseId}`, and `catalog_treatments/{diseaseId}` read server-first (`6 s` timeout) via `FirestoreCatalogLoader`, falling back to Firestore offline cache (`Offline copy (<time>)`) and finally the bundled JSON (`Bundled demo catalogue`), surfaced in the UI via `DataOriginBadge`. Fictional partner brand products retain `isDemo: true`, and orders remain demo-only.
  - `catalog_treatments/{diseaseId}` adds optional `verifiedBy` and `verifiedAt`; verified treatments display `Verified by <name>, <date>` instead of the unverified demo dosage warning (and agent tools pass verification metadata through).
  - `mandi_prices/{cropId}_{cityId}_{yyyy-MM-dd}` stores daily `PKR/maund` entries with `source` (`admin_manual`, `demo_generator`, `amis_import`), optional `sourceNote`, and `isDemo == (source == "demo_generator")`. Queries filter via `FieldPath.documentId` prefix ranges (no composite indexes needed). Missing entries raise `DataUnavailable.noPriceRecorded` (`No price recorded` UI, never guessed prices), and charts containing any `demo_generator` point display `Chart includes demo data`.
  - **Gap-Tolerant Trend & 3-Day Staleness (`SellRules`):** `PriceTrend` regresses against actual calendar-day offsets across gaps (`14`-day window, minimum `5` distinct recorded days). Prices older than `3` Asia/Karachi calendar days are marked stale (`Last recorded <date>` warning), forcing `SellAdvisor` to return `No conclusion (staleData)` and pausing `PriceAlertEvaluator`.
- **Owner Admin Allowlist (`admins/{uid}`):**
  - Client checks admin access strictly via `admins/{uid}` `get` (`allow list, create, update, delete: if false` in [`firestore.rules`](firestore.rules)). Non-admin users never see the Home **Admin tools** tile and `/admin` shows a locked view. All admin writes wait for explicit server acknowledgment.
- **First-Time Console Setup & Daily 5-Minute Routine:**
  1. Publish [`firestore.rules`](firestore.rules) in **Firebase Console → Firestore Database → Rules**.
  2. Open **Debug Seed Data** in the app (`Copy my UID`, never shown in plain text) and create `admins/<your_uid>` in Firebase Console with any field (e.g. `role: "admin"`).
  3. Restart or open the app as admin → tap **Admin tools** on Home → run **Seed Catalogue** (and optionally **Backfill Demo History** to populate missing chart days as `demo_generator` without touching real entries).
  4. **Daily 5-minute routine:** Open **Admin tools**, pick your city and today's Asia/Karachi date, enter real crop prices (PKR/maund), and tap **Save Today's Prices** (jumps >30% require confirmation; records save with `source: "admin_manual"`, `isDemo: false`).

### Google Sign-In & Stable Account Console Setup (A1)

- **Firebase Console Setup (no secrets or client IDs in Dart code):**
  1. In **Firebase Console → Authentication → Sign-in method**, enable the **Google** provider and choose a project support email.
  2. In **Firebase Console → Project Settings → Your apps (`com.fasalguard.app`)**, add the **SHA-1** and **SHA-256** fingerprints of your Android signing keystore. Because `android/app/build.gradle.kts` currently configures `buildTypes.release` with `signingConfigs.getByName("debug")`, the debug keystore's fingerprints cover both debug and current release APKs (add a dedicated release keystore's fingerprints before Play Store distribution).
  3. Re-download the updated `android/app/google-services.json` (which contains the Android OAuth client and Web OAuth client) into `android/app/` (keep it git-ignored/untracked). `google_sign_in` reads `default_web_client_id` automatically from Android resources generated by Google Services.
- **How Linking & Recovery Work in the App (`/account`):**
  - Farmers start immediately with an anonymous session and can tap the Home backup banner (7-day dismissable) or **Profile → Account & Cloud Backup** (`/account`) to link with Google (`linkWithCredential` keeps the same `uid`).
  - After reinstalling or clearing app data, choosing **Continue with Google** detects `credential-already-in-use`, warns before abandoning any temporary session items, and switches back to the previously saved Google `uid` (`signInWithCredential`). Sign-out clears local per-user caches, blocks legacy local re-migration into a fresh session, and starts a clean anonymous `uid`.

### Voice Assistant Audio, Safety & Urdu TTS (M9)

- **Audio Capture & Pause Tolerance (`VoiceRecorder` + `SilenceDetector`):** Uses `record` (`16 kHz` mono PCM16 WAV) and an adaptive hysteresis noise-floor `SilenceDetector` with configurable post-speech pause timeout (`1.5 s` / `2.0 s` default / `3.0 s` / `Manual only`). Temporary cache audio is always deleted right after transcription, cancel, error, backgrounding, or disposal.
- **Structured Transcription & Grounded Speech:** Audio goes to Gemini (`gemini-3.5-flash-lite` via Firebase AI Logic) strictly for transcription (`transcript`, `isSpeech`, `language`, `unclear`), then runs through `AgentRunner` in `AgentInputMode.voice` (`VoiceConfirmationGate` pauses `create_price_alert` and `schedule_spray` until explicit on-screen Confirm/Cancel). Replies with `unverifiedFigures` never auto-speak. In Roman Urdu UI (`ur_Latn`), voice replies are generated in Urdu script (`ur`) so display text and TTS pronunciation match.
- **Android Manifest & Device TTS:** Main [`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) includes `android.permission.RECORD_AUDIO` and `<intent><action android:name="android.intent.action.TTS_SERVICE" /></intent>` inside `<queries>`. On devices missing Urdu voice data, Screen 9 displays step-by-step system TTS setup instructions (`MainActivity` `MethodChannel('com.fasalguard.app/system')` `openTtsSettings` / `openAppSettings`) and keeps voice input and reading answers working without falling back to a wrong-language voice.

### Proactive Notifications & Background Checks (M10)

- **Android Build & Manifest Setup:** `android/app/build.gradle.kts` enables Java 8 core library desugaring (`com.android.tools:desugar_jdk_libs:2.1.4`, `compileSdk = 37`, `minSdk >= 24`, `multiDexEnabled = true`). Main [`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) declares `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED` along with `ScheduledNotificationReceiver` and `ScheduledNotificationBootReceiver` (no `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM` exact-alarm permissions). Monochrome notification icon (`res/drawable/ic_stat_fasalguard.xml`) and `res/raw/keep.xml` preserve resources cleanly in release builds.
- **Channels, Time Zone & Permission UX:** Creates 3 localized Android channels (`spray_reminders`, `weather_alerts` with high importance, `price_alerts`). All reminders schedule with `AndroidScheduleMode.inexactAllowWhileIdle` anchored strictly to `Asia/Karachi` via `KarachiTime`, never embed dosage numbers or buy/sell advice, and omit OS popups at launch (prompting only once after explanation on the farmer's first planned spray or saved price alert). Even when permission is denied, every reminder/alert still logs into the per-account `/notifications` inbox.
- **Periodic Background Check (WorkManager) & OEM Battery Note:** Registers a periodic (`6h`, network-connected) `WorkManager` worker (`BackgroundCheckScheduler`) that initializes Firebase without signing in new anonymous accounts, reloads `SharedPreferences`, evaluates reschedules and price alerts using the shared repositories/evaluators, and awaits dispatch completion. On Oppo / ColorOS devices (`CPH2579`), strict OEM background battery policies can defer or suppress background execution unless unrestricted battery / auto-launch is permitted; Notification Settings includes a localized ColorOS note and an **Open app settings** action.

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
- [x] **L1a — Live User Data on Cloud Firestore:** Owner-scoped `users/{uid}` schema & defensive mappers, offline-first non-blocking `Firestore*Repository` suite + server-enforced `FirestoreScanQuotaStore` (`5/month` Asia/Karachi free cap, immutable `plan`), idempotent `LocalToCloudMigrator`, Splash offline sign-in gate, `firestore.rules` + `firestore.indexes.json` + `firebase.json`, and 20 new unit/widget tests.
- [x] **L1b — Live Catalogue, Mandi Prices & Admin Tools:** Firestore `catalog_*` (`DataOriginBadge`, treatment `verifiedBy`/`verifiedAt`), `mandi_prices` (`FieldPath.documentId` prefix queries, `source` & `includesDemo`, 3-day PKT staleness, `No price recorded` honesty), gap-tolerant `PriceTrend` & `5-in-14d` `SellAdvisor`, owner-only `admins/{uid}` + `/admin` tools console (daily prices w/ >30% confirm, demo backfill, idempotent seed, verify/unverify), hardened `firestore.rules`, and comprehensive unit/widget test suites.
- [x] **M9 — Voice Assistant:** Pause-tolerant 16 kHz mono WAV recorder + adaptive `SilenceDetector`, `GeminiTranscriber`, `VoiceConfirmationGate` for plan-changing actions, `AgentInputMode.voice` + spoken `NumberGuard`, `SystemTtsOutput` (`flutter_tts`) with Urdu availability check & verified-only speech, privacy sheet, transcript edit-and-resend, Screen 9 (`/voice`), mic FAB & Home wiring, and 23 new unit/controller/widget tests.
- [x] **A1 — Stable Account (Google Linking):** `google_sign_in` v7 integration via Firebase Auth (`linkWithGoogle`, `credential-already-in-use` switch dialog, `signOutToNewAnonymous`), clean UID-scoped reload across all Firestore repositories and Riverpod providers with legacy-migrator isolation, `/account` screen, Profile backup card, 7-day dismissable Home card, debug account status line, masked email handling, and unit/widget/RTL test coverage.
- [x] **M10 — Proactive Alerts, Notifications & Notification Center:** `LocalNotificationsService` (`flutter_local_notifications` + `timezone` `Asia/Karachi`, `inexactAllowWhileIdle`, boot receivers, 3 localized channels, Android 13+ permission states & `MethodChannel`), automatic `ReminderSyncService` (evening 18:00 & 30m pre-window, UID/locale reactivity, no dosage leakage), batched weather-reschedule / `needsAttention` notifications & honest price-alert notifications (200-key dedupe, `"Simulated"` / `"Sample data"` labels), `/notifications` center (50-item per-UID inbox, unread Home badge, cold/warm route handling), notification settings sheet with test notification & ColorOS battery card, debug reminder/pending inspection tools, optional `WorkManager` ~6h periodic check, and unit/widget/RTL/scale test suites.
- [x] **M11 — Profile, Free vs Pro & Data Transparency:** Full Profile & Preferences screen (Screen 14) with header, language chip, inline farm profile editing (`EditFarmProfileSheet`), Quick links (`/account`, `/notifications`, voice settings, language switcher, `/about-data`), Free vs. Pro comparison card (`Free` 5/mo vs. `Pro` Rs 299 planned, local per-UID **Demo Pro** sheet synced safely with `firestore.rules`), package version footer via `MethodChannel`, dynamic real-state `/about-data` transparency screen, and relocation of all simulation/test triggers from farmer screens into owner-only `/admin` Demo controls (plus admin-gated order step skip).
- **M12 — Polish & Release:** End-to-end verification on physical Android device and release readiness.
