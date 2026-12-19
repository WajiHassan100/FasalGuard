# FasalGuard — 10-Minute Lab Presentation & Demo Script

A calm, repeatable walkthrough demonstrating FasalGuard's live features, guarded AI behavior, offline honesty, and safety controls without relying on fragile steps or hard-coded scripts.

---

## Pre-Demo Checklist (Complete 10 Minutes Before Presenting)

- **Device & Build:** Install the verified APK on the test Android device (`com.fasalguard.app`), confirm **>= 40% battery**, and turn **Do Not Disturb** off if testing notifications.
- **Connectivity & Firebase Check:**
  - Verify active mobile data or Wi-Fi so Open-Meteo weather, Cloud Firestore, and Firebase AI Logic respond cleanly.
  - Ensure Firebase Console **App Check enforcement for Firebase AI Logic** stays **OFF** when presenting from a sideloaded APK.
- **Audio & Permissions:**
  - Confirm `Microphone` permission is granted (test opening Voice Assistant once).
  - Test media volume (~70%) and confirm Android **Urdu (`ur-PK`) TTS voice** is installed if presenting Urdu spoken replies live.
- **Account & Sample Photo Ready:**
  - Sign in / verify test farm profile (farmer name, district, crops, acres) is loaded. If showcasing owner tools (`/admin`), ensure your linked Google UID exists under `admins/{uid}` and keep today's mandi entry seeded in Firestore.
  - Save 1–2 clear crop leaf images in the phone gallery (healthy leaf + spotted/rust leaf) in case ambient room lighting makes live camera shots blurry.
- **Fallback Verification:** Confirm open browser/Wi-Fi fallback is unnecessary except when intentionally demonstrating offline weather cache behavior.

---

## Step-by-Step Walkthrough (10 Minutes)

### 0. Intro & Cold Launch (0:00 – 0:45)
- **Say:** "FasalGuard is an Android crop advisor for smallholder farmers in Pakistan combining live weather, rule-based spray and mandi decisions, closed-label disease diagnosis, and an Urdu/English voice assistant."
- **Action:** Tap the **FasalGuard** emerald shield-leaf app icon from a cold start (or switch language briefly under **Profile → Language** if starting from onboarding).
- **Expected Result:** Emerald native launch splash transitions directly into **Splash / Home Dashboard** cleanly without a white flash (~1.8–2 s cold start).

### 1. Home Dashboard & Live Weather (0:45 – 2:00)
- **Say:** "At the top, Home greets the farmer by name and shows live weather fetched directly from Open-Meteo for their district—never placeholder figures."
- **Action:** Point to the hero weather card, scroll past the spray suitability strip and the 5-day forecast strip, then scroll down to crop health status, alerts, and quick actions. Tap the top-right **Profile letter avatar**.
- **Expected Result:** Real current temperature, humidity, wind, rain probability, and a clear spray suitability banner appear. Tapping the top-right avatar opens the **Profile** tab directly (not the Google account screen). Tap **Home** tab to continue.

### 2. Crop Doctor & Autonomous Treatment Plan (2:00 – 4:15)
- **Say:** "Unlike unrestricted chatbots, Crop Doctor limits vision output to our closed disease catalog plus healthy and unknown, then lets the AI agent orchestrate tools inside strict safety rails."
- **Action:** Open **Doctor** tab → select a crop matching your saved profile → tap **Gallery** (or Camera) and pick a diseased leaf photo → accept privacy sheet if first run → wait for diagnosis & agent steps.
- **Expected Result:**
  - Diagnosis Result displays disease name, **self-reported confidence** percentage, severity badge, and a clear `"AI suggestion: confirm with an agri expert"` notice.
  - Expand **"What I did"** to show real tool calls (`get_treatment`, `schedule_spray`, `add_to_cart`), dosage confirmation disclaimer, and planned spray window.
  - Tap **"Approve & Order"** (or open **Cart**) to verify recommended medicine was added **for farmer approval** (the AI never places an order automatically).

### 3. Urdu / English Voice Assistant & Safety Gate (4:15 – 6:15)
- **Say:** "Farmers pause while thinking. Our recorder keeps listening across short pauses, shows what was heard first, checks every spoken figure with NumberGuard, and requires explicit tap confirmation before saving alerts or sprays."
- **Action:**
  1. Tap the center **Voice Assistant** mic button (`FAB`), tap mic again, ask a weather or spray question (e.g., *"Should I spray tomorrow?"* or *"Aaj mere shehar ka mausam aur spray ka waqt kaisa hai?"*), pause briefly mid-sentence, then finish.
  2. Next, either speak or tap **Type a question instead** and ask for an action (e.g., *"Schedule a spray for wheat leaf rust"* or *"Set a price alert for wheat"*).
- **Expected Result:**
  - Step 1 shows **"You said"** transcript bubble + editable **Wrong? Edit & resend**, tool trail, and verified spoken reply.
  - Step 2 displays an inline **Confirmation Card** (`Confirm` / `Cancel`) instead of mutating data automatically (`VoiceConfirmationGate`). Tap **Cancel** if you do not want to alter demo tasks, or **Confirm** to execute the exact verified tool.

### 4. Mandi Rates, Sell-Time Advisor & Smart Scheduler (6:15 – 8:00)
- **Say:** "Both Spray Scheduling and Sell/Hold decisions come purely from deterministic code, never LLM guesses. Every record reveals whether it came from admin entry or sample history."
- **Action:**
  - Open **Mandi** tab → inspect today's rate source badge, trend chart (mention `"Chart includes demo data"` if shown, or `"No price recorded"` if unentered for a crop), and nearest grain markets sorted by distance.
  - Open **Sell-Time Advisor** → show the rule-based **Sell Now / Hold / No Conclusion** breakdown and explanation.
  - Open **Scheduler** tab (from Home or Doctor) → point out the 7-day strip with safe **Morning / Evening** windows and calculated per-acre water + medicine totals.
- *(Optional Owner Segment — Only if presenting with Admin UID)*: Open **Profile / Home → Admin tools (`/admin`)**, clearly explain that simulation controls are hidden from regular farmers, trigger **Simulate Rain** or **Simulate Price Hit**, return to Home / Notifications (`/notifications`), point out the honest **"Simulated"** banner/inbox item, and tap **Reset** afterward.

### 5. Agri-Store, Profile, Demo Pro & Data Honesty (8:00 – 9:30)
- **Say:** "Everything simulated or planned—orders, demo Pro, and unverified dosages—is clearly disclosed inside the app."
- **Action:**
  - Open **Store** tab → point out category filters, **Sponsored** partner row label, and open **Cart** → note the **Demo store** strip and Rs. 5,000 free delivery rule (do not submit junk live orders unless testing `/orders/:id`).
  - Open **Profile** tab → point out **Free** monthly quota (`X of 5 scans used`) vs. **Pro (`Rs 299 per month (planned)`)** -> tap **Account & Cloud Backup** briefly (show anonymous vs. Google recovery model) -> open **About this app's data** (`/about-data`).
- **Expected Result:** `/about-data` displays real-time status for Weather, Mandi, Catalogue verification count, Demo Orders, AI/Voice quality setting, and Account/Plan state.

### 6. Wrap-Up & Q&A Transition (9:30 – 10:00)
- **Say:** "FasalGuard shows how agentic AI can stay accountable in agriculture: rule-based decisions, offline Firestore/Open-Meteo resilience, explicit farmer confirmations, and transparent labeling of live versus sample data."

---

## If Something Fails Live (Calm Fallbacks)

- **Gemini / Voice returns temporary error:**
  - Switch smoothly to **Type a question instead** in `/voice` to confirm whether mic vs. network caused it, or demonstrate the offline **Home Weather, Mandi Advisor, Spray Scheduler, Store, and About Data** screens which work offline without Gemini. Remind evaluators clearly if Wi-Fi/quota caused the AI timeout.
- **No Urdu voice speaks out loud:**
  - Show the verified Urdu text reply and explain the Android **Urdu TTS voice pack** requirement visible under **Voice Settings** (app intentionally avoids reading Urdu with an English accent).
- **Camera capture fails or gives `"Not sure"` diagnosis:**
  - Show how **"Not sure"** safely protects the farmer (zero treatment, zero cart addition, retake tips shown), then re-test using the pre-saved crisp leaf photo from **Gallery**.
- **Mandi shows `"No price recorded"` or `"No conclusion"`:**
  - Point out this is intentional honesty (FasalGuard never invents missing market prices). Switch to a crop/city with recent Firestore entries or show how `Admin tools` records today's price live.
- **Network drops completely during demo:**
  - Point out live Firestore `100 MB` persistence cache + Open-Meteo `6-hour` offline weather cache (`"Last updated ... (offline)"`), showing FasalGuard still loads tasks, cart, and cached forecasts gracefully.
