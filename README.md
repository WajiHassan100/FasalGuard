# FasalGuard (Farmer Crop Advisor)

An Android-first Flutter application built for smallholder farmers in Pakistan (`com.fasalguard.app`, v`1.0.0+1`). FasalGuard combines offline-capable Material 3 ergonomics and Urdu/English voice-first interaction with a guarded tool-calling agent for crop disease diagnosis, weather-aware spray scheduling, mandi market analysis, and agri-input shopping.

---

## Features by Screen

- **Splash, Language & Farm Onboarding (Screens 1–4):** Language selection (`en`, `ur` RTL, `ur_Latn` Roman Urdu LTR), real Google Sign-In onboarding (saving and restoring cloud farm data) with a local guest option, city & crop setup, and a first-launch anonymous Firebase Auth connectivity gate.
- **Home Dashboard (Screen 5, `/`):** Live Open-Meteo current weather scene hero card, rule-based spray suitability banner, prioritized gradient **Today's focus** card, 2 featured + 3 compact quick actions, 5-day forecast strip, crop summary cards, mandi sparkline snapshot, deduplicated Alerts (capped at 2 + **View all**), unread notifications badge (`/notifications`), and top-right avatar (with a subtle dot while anonymous) opening **My Profile**.
- **Crop Doctor & Diagnosis Plan (Screens 6–7, `/crop-doctor`, `/crop-doctor/result/:scanId`):** Closed-set leaf photo diagnosis, confidence & photo quality gating, local image storage, and an autonomous agent pipeline (`get_treatment` → `schedule_spray` → `add_to_cart`) with a live expandable step trail and `"Approve & Order"` handoff.
- **Smart Spray Scheduler (Screen 8, `/scheduler`):** 7-day weather-integrated spray calendar, farm-acre dosage calculation, automatic rule-based rescheduling (`morning` / `evening` safe windows) when rain/wind/heat strikes, and a 20-entry reschedule event log.
- **Urdu & English Voice Assistant (Screen 9, `/voice`):** Tap-to-speak microphone capture tolerant of natural thinking pauses (`2.0 s` default, configurable), live transcription preview with `"Wrong? Edit & resend"`, explicit **Voice Confirmation Cards** before `create_price_alert` or `schedule_spray`, typed fallback input, and verified-only spoken replies.
- **Mandi Rates & Sell-Time Advisor (Screens 10–11, `/mandi`, `/mandi/advisor`):** Daily PKR/maund rates across 10 Pakistani grain markets sorted by Haversine distance, custom `CustomPaint` 7d/30d price trend charts, deterministic **Sell Now / Hold / No Conclusion** decisions, and persisted target-price alerts.
- **Agri-Store, Cart & Order Tracking (Screens 12–13, `/store`, `/cart`, `/orders`, `/orders/:orderId`):** Localized product search & crop/category filters, verified partner badges, bundled product photos matching exact `assets/images/products/<productId>.webp` IDs alongside deterministic `ProductPackArt` fallback illustrations (`"Pack illustration, not an actual photo."` caption when illustration is shown), persisted Cart with free-delivery threshold (`Rs. 5,000`), **Cash on Delivery**, **JazzCash**, and **EasyPaisa** checkout with copyable merchant account details, WhatsApp payment screenshot launch (`0316-9000344`), and live payment/order status tracking.
- **Profile, Plan, Data Transparency & Admin (Screen 14, `/profile`, `/account`, `/about-data`, `/notifications`, `/admin`):** Inline farm profile editing, Google account linking/switching (`/account`), notification center & Android settings links, **Free vs. Pro** tier comparison with **JazzCash / EasyPaisa + WhatsApp** upgrade requests and local **Demo Pro** trial mode, **About this app's data** live status dashboard, and owner-only **Admin tools** row (visible exclusively to admins from Profile `/profile`) gated by Firestore `admins/{uid}`.

---

## Architecture

### Layers & State Management
- **Feature-first Clean Architecture (`lib/features/*`):** Pure `domain/` models and deterministic rules, interface-backed `data/` repositories (Cloud Firestore, Open-Meteo HTTP, Android method channels, `SharedPreferences` backups), and `presentation/` Riverpod providers + Material 3 widgets.
- **Central Theme & Localization (`lib/core/theme/`, `lib/core/l10n/`):** Material 3 tokens (`#1B5E3A` Emerald, `#E5981A` Harvest Gold, `#7A431D` Soil Brown, `#D9383A` Coral Warning, `#E8F5E9` Mint), 3-level emerald-tinted elevation, gradients, offline bundled `NotoSans` / `NotoNaskhArabic`, RTL layout support, reduced-motion awareness, and verified zero-overflow across both `360×800` and `360×640` viewports at `1.3×` system font scale.
- **Routing (`lib/core/router/app_router.dart`):** `GoRouter` with onboarding redirects and strictly `kDebugMode`-guarded developer routes (`/debug/data`, `/debug/agent`, `/debug/tts`).

### Agent Loop & Safety Rails
- **Model & Config (`lib/features/agent/`):** Firebase AI Logic (`firebase_ai` using `gemini-3.5-flash-lite`), `maxToolRounds = 6`, `perToolTimeout = 10 s`, `totalTimeout = 45 s`, `maxHistoryTurns = 12`.
- **10 Guarded Tools:** Weather, spray suitability, spray scheduling, disease treatment lookup, store catalog search, cart item approval (`source: agent`), farm summary (city/acres/crops only — never phone, name, address, or `uid`), mandi prices, sell-time advisor, and price alerts. **There is no payment or order placement tool.**
- **Rule-Based Authority & `NumberGuard`:** Facts, prices, dosages, spray dates, and Sell/Hold outcomes always originate from deterministic Dart tools; the LLM only explains tool outputs, and `NumberGuard` verifies spoken/printed digits against verified tool outputs.
- **Voice Pipeline (`lib/features/voice/`):** `record` (`16 kHz` mono WAV) + hysteresis `SilenceDetector` → Gemini structured transcription → `AgentRunner` (`VoiceConfirmationGate` intercepts alert/spray mutations until tapped) → `SystemTtsOutput` (`flutter_tts` with Urdu voice availability checks). Temporary audio files are deleted right after processing.
- **Proactive Notifications (`lib/features/notifications/`):** `flutter_local_notifications` + `Asia/Karachi` `timezone` (`inexactAllowWhileIdle`, boot-safe receivers, zero exact-alarm permissions), 3 localized channels, per-UID 50-item inbox, and optional 6-hour `WorkManager` periodic check.

```text
lib/
  main.dart, app.dart
  core/
    constants/    Route and storage constants
    data/         LocalizedText, DemoDataPolicy, DataUnavailable, SeedValidator,
                  FirestorePaths, FirestoreSyncHelper, LocalToCloudMigrator, providers
    l10n/         ARB files (en, ur, ur_Latn), generated localizations, locale controller
    router/       GoRouter configuration and onboarding/auth redirects
    services/     Firebase startup (App Check + persistence), version channel, timing
    theme/        Material 3 colors, typography, and spacing tokens
  shared/
    widgets/      PrimaryButton, SecondaryButton, AppCard, StatusChip, IconBadge,
                  SponsoredBadge, SectionHeader, DemoDataLabel, DataOriginBadge,
                  StatusBanner, TreatmentVerificationBanner, EmptyStateCard,
                  EmptyStateIllustration, ErrorStateCard, ShimmerSkeletonBox,
                  StaggeredEntrance, CountUpNumber, PriceLineChart,
                  AgentActivityTimeline, FasalAppBar, AppShellScaffold
  features/
    onboarding/ account/ auth/ profile/ crops/ diseases/
    store/ cart/ orders/ mandi/ weather/ scheduler/
    agent/ crop_doctor/ voice/ admin/ notifications/ home/
```

---

## What Is Live and What Is Sample

Every screen reports its source truthfully in-app and under **Profile → About this app's data** (`/about-data`):

| Domain | Status in App | Details & Honesty Rules |
| :--- | :--- | :--- |
| **Weather & Spray Windows** | **Live API + Offline Cache** | Live Open-Meteo `/v1/forecast` (`Asia/Karachi`, lat/lon of city only). Caches last response for up to **6 hours** (`Last updated <time> (offline)`); older failures show `"Weather unavailable"` with retry rather than fabricated numbers. |
| **Farmer Profile, Tasks, Alerts & Cart** | **Live Cloud Firestore** | Stored under owner-scoped `users/{uid}` (anonymous Firebase Auth or linked Google account) with `100 MB` offline persistence cache and one-time migration from local `SharedPreferences`. Scan leaf images stay **local** on device. |
| **Mandi Prices** | **Live Firestore + Labeled Sample History** | Daily `mandi_prices` records carry `source` (`admin_manual`, `amis_import`, or `demo_generator`) and `isDemo`. Missing prices display `"No price recorded"`; prices >3 Karachi days old become stale (`No conclusion (staleData)`). Charts with any `demo_generator` entry state `"Chart includes demo data"`. |
| **Catalogue & Treatments** | **Live Firestore with Bundled Fallback** | `catalog_products`, `catalog_diseases`, and `catalog_treatments` load from Firestore first (`6 s` timeout), then offline cache, then bundled JSON seeds via `DataOriginBadge`. Fictional partner products carry `isDemo: true`; treatments display `Verified by <name>, <date>` once expert-verified, otherwise a sample-dosage confirmation warning. |
| **Orders & Agri-Store Checkout** | **Simulated / Demo Only** | Cash-on-Delivery orders snapshot cart pricing locally/under `users/{uid}/orders` and advance on a simulated delivery timer (`Demo order` / `Demo tracking`); no money is charged and no physical delivery occurs. |
| **Free vs. Pro Subscription** | **Real Limit + Simulated Upgrade** | Free tier enforces **5 Crop Doctor scans per Karachi calendar month** via `firestore.rules`. Planned Pro pricing is shown as `Rs 299 per month (planned)` with no real payment gateway; tapping upgrade toggles a local per-account **Demo Pro** switch. |
| **Admin Simulation Controls** | **Owner-Only Simulated Events** | In-memory `"Simulate rain"` and `"Simulate price hit"` tools live exclusively under owner-only **Admin tools** (`/admin`) and mark triggered notifications/alerts as simulated. |

---

## Setup & Deployment

### 1. Local Development
1. Install Flutter (`3.47.3+`), Dart (`3.13+`), and Android SDK (`compileSdk = 37`, `minSdk >= 24`).
2. Place your Firebase Android config at `android/app/google-services.json` (git-ignored; never committed).
3. Fetch packages and generate localization code:
   ```bash
   flutter pub get
   flutter gen-l10n
   flutter run
   ```
   - **Google Sign-In Onboarding:** Farmers can sign in with Google during onboarding to back up or restore their farm profile and data, or continue as a guest and link Google later from **Profile → Account**. Delivery phone contact in Cart is optional.

### 2. Firebase Console, Security Rules & Indexes
- **Firestore Rules:** Publish [`firestore.rules`](firestore.rules) in **Firebase Console → Firestore Database → Rules** (or via `firebase deploy --only firestore`). All queries sort in Dart so [`firestore.indexes.json`](firestore.indexes.json) stays empty without composite indexes.
- **Google Sign-In (`A1`):** Enable the **Google** sign-in provider in Firebase Authentication, register your Android keystore **SHA-1** and **SHA-256** fingerprints under **Project Settings → Your apps (`com.fasalguard.app`)**, and refresh `android/app/google-services.json`. *(Note: `android/app/build.gradle.kts` currently signs `release` with the `debug` signing config for sideloaded testing; configure a dedicated upload keystore before Play Store submission and keep `allowBackup` policy aligned with production privacy requirements.)*
- **Firebase App Check:** Debug builds register `AndroidDebugProvider`; register printed debug token UUIDs under **App Check → Apps → Manage debug tokens**. Release builds activate `AndroidPlayIntegrityProvider`.

### 3. Admin Setup (`admins/{uid}`) & Daily Mandi Routine
1. Launch a debug build, open **Debug Seed Data** (`/debug/data`), tap **Copy my UID**, and link your Google account under `/account` so the UID persists across reinstalls.
2. In Firebase Console Firestore, manually create document `admins/<your_uid>` (e.g., field `role: "admin"`). Client apps can only read their own `admins/{uid}` document (`list/create/update/delete` denied by rules).
3. Restart the app → open **Admin tools** (`/admin` from Profile) → run **Seed Catalogue** once, verify treatments as needed, and optionally backfill missing demo history days.
4. **Daily entry & Payment Approvals:** Open **Admin tools** to review pending JazzCash/EasyPaisa store orders and Pro subscription requests (verify WhatsApp screenshots, add an optional status update note, approve/pack or activate Pro, or reject), enter daily market prices (`PKR/maund`), or use bulk paste (`admin_manual` / `amis_import`) with a required source note.
5. **Bundled Payment Logos:** Official [`jazzcash.png`](assets/images/payments/jazzcash.png) and [`easypaisa.jpg`](assets/images/payments/easypaisa.jpg) brand assets live under [`assets/images/payments/`](assets/images/payments/README.md) with automatic fallback emblems if an asset fails to decode.

---

## Test Commands

Run static analysis and the full automated test suite (uses fake repositories/Firestore/models — no live network or Firebase project calls):

```bash
flutter analyze --no-pub
flutter test --no-pub
```

Run the localization parity, 3-locale RTL + `1.3×` text-scale overflow sweep, and empty/error degradation suite specifically:

```bash
flutter test --no-pub test/features/quality/localization_and_layout_sweep_test.dart
```

Build a release APK locally:

```bash
flutter build apk --release --no-pub
```

---

## Troubleshooting

- **Sideloaded Release APK & App Check / Play Integrity:**
  - Verified on device (`CPH2579`, v`1.0.0+1` release APK): Play Integrity does not attest sideloaded APKs installed outside Google Play. Keep **Firebase App Check Enforcement OFF** for **Firebase AI Logic** while demonstrating or sideloading release APKs directly (`What is the weather in Multan today?` and agent tools succeed end-to-end when unenforced); turn enforcement **ON** only for Google Play Store / Internal Testing builds.
  - On debug builds where AI Logic returns App Check failure, confirm the device's `DebugAppCheckProvider` UUID is listed in Firebase Console.
- **Google Sign-In `DEVELOPER_ERROR` (Code 10):**
  - Usually caused by a missing **SHA-1 / SHA-256** fingerprint on `com.fasalguard.app` or a stale `google-services.json` missing the Web OAuth client (`default_web_client_id`). Register the active keystore fingerprints and re-download `google-services.json`.
- **Missing Urdu Voice in TTS:**
  - Android system speech requires an offline/online Urdu (`ur-PK`) voice pack. Screen 9 checks TTS language support honestly without falling back to an English voice on Urdu text and provides a one-tap **Open TTS Settings** shortcut so you can install **Speech Recognition & Synthesis from Google** Urdu data.
- **Oppo / ColorOS Background Alerts & WorkManager:**
  - Aggressive OEM battery savers (`CPH2579` ColorOS) pause background workers and notifications unless **Unrestricted** battery usage / auto-launch is enabled under Android **App Info**.
- **Microphone Permission Denied:**
  - If permanent denial occurs, Voice Assistant displays a calm inline **Open App Settings** action to grant `Microphone` (`RECORD_AUDIO`).

---

## Module Roadmap

- [x] **M0 — Foundation:** Project structure, Firebase Auth, Riverpod, GoRouter, Material 3 base theme, offline fonts, 3-language l10n (`en` / `ur` / `ur_Latn`).
- [x] **M1 — Onboarding & Auth:** Splash, language switcher, Google Sign-In onboarding (plus optional guest start), farm profile setup, router guards.
- [x] **M2 — Data Layer & Seed Data:** Curated JSON seeds, `SeedValidator`, `DemoDataPolicy`, repositories, deterministic generator.
- [x] **M3 — Weather & Home:** `INTERNET` manifest fix, live Open-Meteo 7-day forecast + 6h cache, `SprayAdvisor`, shell & Home Dashboard.
- [x] **M4 — Agri-Store & Cart:** Store catalog browsing, filters, cart rules, `CartService`, COD checkout & order tracking.
- [x] **R1 — Visual Restyle:** Material 3 Emerald/Harvest Gold/Soil Brown design system across screens + RTL/scale tests.
- [x] **M5 — Mandi & Sell Advisor:** Haversine nearest markets, `PriceLineChart`, `PriceTrend`, rule-based `SellAdvisor`, price alerts.
- [x] **M6 — Smart Spray Scheduler:** Persistable spray tasks, dosage planner, weather auto-reschedule service, week calendar.
- [x] **M7 — Agent Core:** `firebase_ai` (`gemini-3.5-flash-lite`), 10 validated tools, `AgentRunner`, `NumberGuard`, activity timeline.
- [x] **M8 — Crop Doctor:** Closed-set vision diagnosis, scan quota/records, autonomous `TreatmentPlanOrchestrator`, Screens 6–7.
- [x] **L1a — Live User Data:** Owner-scoped Cloud Firestore (`users/{uid}`), offline writes, migrator, `firestore.rules`.
- [x] **L1b — Live Catalogue & Admin:** Live Firestore catalog/mandi prices, expert verification, `/admin` daily/bulk tools.
- [x] **M9 — Voice Assistant:** Pause-tolerant 16 kHz capture, structured transcription, `VoiceConfirmationGate`, localized speech output.
- [x] **A1 — Stable Account:** `google_sign_in` account linking/recovery preserving `uid` and admin roles cleanly.
- [x] **M10 — Notifications & Alerts:** Localized channels, `Asia/Karachi` reminders, batched alert inbox, `WorkManager` periodic checks.
- [x] **M11 — Profile, Free vs Pro & Transparency:** Screen 14 Profile tab, inline farm editor, **Demo Pro** toggle, `/about-data`, test controls moved to `/admin`.
- [x] **M12 — Polish & Release:** Avatar→Profile fix, dead code/log/string cleanup, adaptive+monochrome launcher icon & splash, quality & overflow sweeps, release device audit, README & demo script.
- [x] **UI Upgrade — Phase 1 & Phase 2:** Design system tokens, `ShimmerSkeletonBox`, `CountUpNumber`, `EmptyStateIllustration`, calmer Home hierarchy (anonymous avatar dot, Profile admin link, distinct Focus card, 2+3 Quick Actions, deduplicated capped Alerts), deterministic `ProductPackArt` + optional `assets/images/products/` overrides, cross-screen roll-out, and `360×640` `1.3×` layout sweeps.
