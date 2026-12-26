/* FasalGuard Landing Page Interactivity */
(() => {
  'use strict';

  // Verified facts strictly aligned with FasalGuard production code
  const I18N = {
    en: {
      dir: 'ltr',
      isUrdu: false,
      navLoop: 'How It Works',
      navScreens: 'App Screens',
      navSafety: 'AI Guardrails',
      navPricing: 'Plans',
      navFaq: 'FAQ',
      navCta: 'Get Android APK',
      eyebrow: 'Built for Pakistani Farmers · Offline-First Android App',
      heroTitle: 'Scan crop disease, check <span class="accent">mandi rates</span>, and speak in Urdu.',
      heroLead:
        'FasalGuard pairs Gemini multimodal vision and trilingual voice with strict rule-based agricultural safeguards—so farmers get verified dosage plans, spray timing from live Open-Meteo forecasts, and honest mandi market guidance even on 3G or offline fields.',
      ctaPrimary: 'Download Android APK (v1.0)',
      ctaSecondary: 'Explore Interactive Screens',
      m1Label: 'Guarded Agent Tools',
      m2Label: 'Catalogued Crop Diseases',
      m3Label: 'Pakistani Grain Markets',
      m4Label: 'Languages incl. RTL Urdu',
      phoneGreeting: 'Assalam-o-Alaikum, Kisan',
      phoneCity: 'Multan · 26 Dec',
      phoneCond: 'Clear Night · Dry Air',
      phoneHum: 'Humidity 38%',
      phoneWind: 'Wind 7 km/h',
      phoneRain: 'Rain 0%',
      phoneSpray: 'Safe to spray window: 6:00 AM – 10:00 AM',
      phoneFocusChip: "TODAY'S FOCUS",
      phoneFocusTitle: 'Wheat Leaf Rust watch',
      phoneFocusDesc: 'Next preventive fungicide spray due tomorrow 6:30 AM. Tap to review dosage plan.',
      phoneFocusBtn: 'Open Spray Schedule',
      qa1Title: 'Crop Doctor',
      qa1Sub: 'Leaf scan & dosage',
      qa2Title: 'Ask in Urdu',
      qa2Sub: '2.0s pause tolerant',
      navHome: 'Home',
      navMandi: 'Mandi',
      navScan: 'Voice',
      navStore: 'Store',
      navProfile: 'Profile',
      loopKicker: '4-Stage Farmer Loop',
      loopHeading: 'From leaf symptom to safe spray & profitable harvest',
      safetyKicker: 'Deterministic Safety Architecture',
      safetyHeading: 'AI never guesses numbers, dosages, or sell decisions',
      bentoKicker: 'Complete Platform',
      bentoHeading: 'Designed for real Pakistani field conditions',
      pricingKicker: 'Plans & Business Model',
      pricingHeading: 'Accessible to smallholders, built for ecosystem scale',
      archKicker: 'Engineering Stack',
      archHeading: 'Reliable offline architecture with server-enforced rules',
      faqKicker: 'Questions & Answers',
      faqHeading: 'Frequently Asked Questions',
    },
    ur: {
      dir: 'rtl',
      isUrdu: true,
      navLoop: 'طریقہ کار',
      navScreens: 'ایپ اسکرینز',
      navSafety: 'تحفظاتی نظام',
      navPricing: 'پلانز',
      navFaq: 'سوالات',
      navCta: 'اینڈرائیڈ APK حاصل کریں',
      eyebrow: 'پاکستانی کسانوں کے لیے · آف لائن اینڈرائیڈ ایپ',
      heroTitle: 'فصل کی بیماری پہچانیں، <span class="accent">منڈی ریٹ</span> دیکھیں اور اردو میں بات کریں۔',
      heroLead:
        'فصل گارڈ جیمینائی AI وژن اور اردو وائس اسسٹنٹ کو سخت زرعی اصولوں کے ساتھ جوڑتا ہے—تاکہ کسانوں کو مستند دوا کی مقدار، موسم کے مطابق اسپرے کا وقت اور منڈی کی درست رہنمائی کمزور انٹرنیٹ پر بھی مل سکے۔',
      ctaPrimary: 'اینڈرائیڈ APK ڈاؤن لوڈ کریں',
      ctaSecondary: 'ایپ اسکرینز دیکھیں',
      m1Label: 'مستند ایجنٹ ٹولز',
      m2Label: 'فصلوں کی بیماریاں',
      m3Label: 'پاکستانی غلہ منڈیاں',
      m4Label: 'زبانیں (بشمول اردو)',
      phoneGreeting: 'السلام علیکم، کسان بھائی',
      phoneCity: 'ملتان · 26 دسمبر',
      phoneCond: 'صاف رات · خشک ہوا',
      phoneHum: 'نمی 38%',
      phoneWind: 'ہوا 7 km/h',
      phoneRain: 'بارش 0%',
      phoneSpray: 'اسپرے کے لیے محفوظ وقت: صبح 6 تا 10 بجے',
      phoneFocusChip: 'آج کی ترجیح',
      phoneFocusTitle: 'گندم کے پتے کے زنگ کا جائزہ',
      phoneFocusDesc: 'اگلا احتیاطی اسپرے کل صبح 6:30 بجے طے ہے۔ خوراک دیکھنے کے لیے کھولیں۔',
      phoneFocusBtn: 'اسپرے شیڈول کھولیں',
      qa1Title: 'فصل ڈاکٹر',
      qa1Sub: 'پتے کا معائنہ',
      qa2Title: 'اردو میں پوچھیں',
      qa2Sub: 'قدرتی وقفے کے ساتھ',
      navHome: 'ہوم',
      navMandi: 'منڈی',
      navScan: 'آواز',
      navStore: 'اسٹور',
      navProfile: 'پروفائل',
      loopKicker: '4 مراحل کا کسان نظام',
      loopHeading: 'بیماری کی تشخیص سے محفوظ اسپرے اور بہتر منافع تک',
      safetyKicker: 'تحفظاتی اصول اور درستگی',
      safetyHeading: 'AI کبھی اندازے سے دوا کی مقدار یا فروخت کا فیصلہ نہیں کرتا',
      bentoKicker: 'مکمل پلیٹ فارم',
      bentoHeading: 'پاکستان کے دیہی حالات اور کسانوں کی سہولت کے مطابق',
      pricingKicker: 'پلانز اور بزنس ماڈل',
      pricingHeading: 'چھوٹے کسانوں کے لیے مفت، پرو کے ساتھ لامحدود سہولت',
      archKicker: 'تکنیکی ڈھانچہ',
      archHeading: 'مضبوط آف لائن کیش اور محفوظ کلاؤڈ سیکیورٹی',
      faqKicker: 'سوال و جواب',
      faqHeading: 'عام پوچھے جانے والے سوالات',
    },
    ur_Latn: {
      dir: 'ltr',
      isUrdu: false,
      navLoop: 'Kaam Kaise Karta Hai',
      navScreens: 'App Screens',
      navSafety: 'AI Hifazat',
      navPricing: 'Plans',
      navFaq: 'Sawaalat',
      navCta: 'Android APK Hasil Karein',
      eyebrow: 'Pakistani Kisanon ke Liye · Offline-First Android App',
      heroTitle: 'Fasal ki bimari pehchanein, <span class="accent">mandi rate</span> dekhein aur Urdu mein bolein.',
      heroLead:
        'FasalGuard Gemini AI aur Urdu voice assistant ko pakkay zarai rules ke saath jorta hai—taake kisan ko sahi dawa ki miqdaar, Open-Meteo mausam ke mutabiq spray time aur mandi ka sachcha mashwara kam signal par bhi mile.',
      ctaPrimary: 'Android APK Download Karein',
      ctaSecondary: 'App Screens Dekhein',
      m1Label: 'Validated Agent Tools',
      m2Label: 'Catalogued Bimariyan',
      m3Label: 'Pakistani Ghalla Mandiyan',
      m4Label: 'Zabaanein (Urdu RTL samet)',
      phoneGreeting: 'Assalam-o-Alaikum, Kisan Bhai',
      phoneCity: 'Multan · 26 Dec',
      phoneCond: 'Saaf Raat · Khushk Hawa',
      phoneHum: 'Nami 38%',
      phoneWind: 'Hawa 7 km/h',
      phoneRain: 'Baarish 0%',
      phoneSpray: 'Spray ke liye mehfooz waqt: Subah 6 – 10 baje',
      phoneFocusChip: 'AAJ KA FOCUS',
      phoneFocusTitle: 'Gandum leaf rust par nazar',
      phoneFocusDesc: 'Agla preventive spray kal subah 6:30 AM par hai. Miqdaar dekhne ke liye kholein.',
      phoneFocusBtn: 'Spray Schedule Kholein',
      qa1Title: 'Crop Doctor',
      qa1Sub: 'Patte ka scan aur plan',
      qa2Title: 'Urdu Mein Poochein',
      qa2Sub: '2.0s pause sahulat',
      navHome: 'Home',
      navMandi: 'Mandi',
      navScan: 'Voice',
      navStore: 'Store',
      navProfile: 'Profile',
      loopKicker: '4-Step Kisan Loop',
      loopHeading: 'Bimari ki pehchan se mehfooz spray aur munafa-bakhsh farokht tak',
      safetyKicker: 'Rule-Based Hifazati Nizam',
      safetyHeading: 'AI kabhi andaze se dawa ki miqdaar ya bechne ka faisla nahi karta',
      bentoKicker: 'Mukammal Platform',
      bentoHeading: 'Asli Pakistani khet aur kam network ke liye tayyar',
      pricingKicker: 'Plans aur Business Model',
      pricingHeading: 'Aam kisan ke liye muft, Pro ke saath unlimited scans',
      archKicker: 'Engineering Stack',
      archHeading: 'Offline cache aur server-side security rules ke saath',
      faqKicker: 'Aam Sawaalat',
      faqHeading: 'Aksar Pooche Jaane Wale Sawaalat',
    },
  };

  const SHOWCASE_DATA = {
    home: {
      badge: 'Screen 1 · Smart Daily Dashboard',
      title: 'Hyper-local weather, spray window, and your top priority in one glance',
      desc: 'FasalGuard opens directly into an illustrated day/night weather hero synced to Asia/Karachi time and 6-hour cached Open-Meteo forecasts. The deterministic SprayAdvisor immediately computes whether wind speed, rain chance, and temperature allow safe spraying.',
      bullets: [
        'Time-of-day greeting with city chip and Karachi date',
        'Custom-painted weather hero showing live clear, cloudy, rain, fog, or night skies',
        "Single top-priority 'Today's Focus' card instead of cluttered alerts",
        'Quick actions for Crop Doctor, Urdu Voice, Mandi Rates, Spray Planner, and Store',
      ],
      guardNote: 'Rule check: Spray safety is calculated purely by code thresholds on wind, temperature, and precipitation—never guessed.',
      renderDevice: () => `
        <div class="preview-appbar">
          <span>Home Advisory · Multan</span>
          <span class="p-chip">Online · 6h cache</span>
        </div>
        <div class="preview-body">
          <div class="p-card p-card-mint">
            <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:4px;">
              <strong>Spray Suitability</strong>
              <span class="p-chip">SAFE WINDOW</span>
            </div>
            <div style="color:#13462B;font-weight:700;">6:00 AM – 10:00 AM Today</div>
            <div style="color:#5D5045;font-size:0.74rem;margin-top:2px;">Wind 7 km/h · Temp 18°C · Rain probability 0%</div>
          </div>
          <div class="p-card">
            <div style="display:flex;justify-content:space-between;margin-bottom:6px;">
              <strong>5-Day Forecast Strip</strong>
              <span style="color:#7A6E63;font-size:0.72rem;">Open-Meteo</span>
            </div>
            <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:6px;text-align:center;font-size:0.72rem;">
              <div style="background:#E8F5E9;padding:6px;border-radius:10px;"><strong>Today</strong><br/>21°/9°<br/><span style="color:#1B5E3A;">● Safe</span></div>
              <div style="background:#FAF7EF;padding:6px;border-radius:10px;"><strong>Sun</strong><br/>22°/10°<br/><span style="color:#1B5E3A;">● Safe</span></div>
              <div style="background:#FAF7EF;padding:6px;border-radius:10px;"><strong>Mon</strong><br/>19°/11°<br/><span style="color:#E5981A;">● Caution</span></div>
              <div style="background:#FAF7EF;padding:6px;border-radius:10px;"><strong>Tue</strong><br/>16°/9°<br/><span style="color:#D9383A;">● Rain</span></div>
            </div>
          </div>
          <div class="p-card">
            <div style="display:flex;justify-content:space-between;align-items:center;">
              <strong>Wheat · Multan Snapshot</strong>
              <strong style="color:#1B5E3A;">Rs. 3,950 / 40kg</strong>
            </div>
            <div style="font-size:0.72rem;color:#7A6E63;margin-top:3px;">Source: AMIS Punjab · Recorded 26 Dec 2026</div>
          </div>
        </div>
      `,
    },
    doctor: {
      badge: 'Screens 2–4 · Crop Doctor & Treatment Plan',
      title: 'Leaf photo diagnosis paired with catalogue-verified dosage cards',
      desc: 'Snap or upload an infected leaf photo for Wheat, Rice, Cotton, Sugarcane, or Maize. Gemini Vision identifies candidate diseases across 13 curated catalog entries, while DiagnosisRules blocks low-confidence guesses and pulls exact per-acre treatment numbers from the verified catalogue.',
      bullets: [
        'Low-confidence gate returns an honest "Unclear photo — please retake" notice',
        'Displays exact active ingredient, per-acre dosage, water volume, and PHI days',
        'Transparently badges unverified vs expert-verified dosage guidance',
        'Matches recommended crop protection packs directly to the Agri-Store cart',
      ],
      guardNote: 'Safety guardrail: Dosage units (ml/acre, g/L) come strictly from TreatmentDatabase records—the LLM cannot invent spray concentrations.',
      renderDevice: () => `
        <div class="preview-appbar">
          <span>Crop Diagnosis Result</span>
          <span class="p-chip">Wheat · High Conf.</span>
        </div>
        <div class="preview-body">
          <div class="p-card p-card-mint">
            <div style="display:flex;justify-content:space-between;align-items:center;">
              <strong style="font-size:0.9rem;">Wheat Yellow (Stripe) Rust</strong>
              <span class="p-chip">Puccinia striiformis</span>
            </div>
            <div style="font-size:0.74rem;color:#5D5045;margin-top:4px;">Yellow-orange pustules in linear stripes along leaf blade. Early foliar intervention advised.</div>
          </div>
          <div class="p-card">
            <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:6px;">
              <strong>Verified Treatment Plan</strong>
              <span class="p-chip p-chip-gold">Expert Curated</span>
            </div>
            <div style="display:grid;gap:5px;font-size:0.75rem;">
              <div><strong>Active:</strong> Propiconazole 25% EC</div>
              <div><strong>Dosage:</strong> 200 ml / acre in 100 L water</div>
              <div><strong>Pre-Harvest Interval:</strong> 21 days</div>
            </div>
          </div>
          <div class="p-card" style="display:flex;align-items:center;gap:10px;">
            <img src="assets/prod_propiconazole_25ec.webp" alt="Propiconazole 25% EC bottle" style="width:48px;height:48px;object-fit:contain;background:#F1F0EC;border-radius:8px;padding:3px;" />
            <div style="flex:1;">
              <div style="font-weight:700;font-size:0.78rem;">Propiconazole 25% EC (250 ml)</div>
              <div style="color:#1B5E3A;font-weight:700;font-size:0.76rem;">Rs. 1,450 · Add to Cart</div>
            </div>
          </div>
        </div>
      `,
    },
    voice: {
      badge: 'Screen 11 · Trilingual Voice & Tool Agent',
      title: 'Speak naturally in Urdu or English—every action passes a confirmation card',
      desc: 'Built for low-literacy accessibility in the field: SilenceDetector waits 2.0 seconds through natural breathing pauses before finalizing speech. Gemini 3.5 Flash Lite invokes up to 10 validated read/write tools, and every reply is read aloud clearly via Gemini TTS.',
      bullets: [
        'Handles Urdu script, Roman Urdu, and English with code-switching tolerance',
        'NumberGuard checks every digit, price, and quantity in spoken responses',
        'Side-effect actions (adding spray tasks, price alerts, cart items) trigger a Confirmation Card',
        'Quick follow-up prompt chips and configurable silence timeout in Profile',
      ],
      guardNote: 'Agent contract: Read queries execute automatically within a 45s budget; mutations always require farmer tap confirmation.',
      state: 'reply',
      renderDevice: function () {
        const isConfirm = this.state === 'confirm';
        return `
          <div class="preview-appbar">
            <span>Voice Kisan Assistant</span>
            <span class="p-chip">Urdu · 2.0s VAD</span>
          </div>
          <div class="preview-body">
            <div class="mini-switcher">
              <button type="button" class="mini-sw-btn ${!isConfirm ? 'active' : ''}" data-voice-mode="reply">Urdu Reply + TTS</button>
              <button type="button" class="mini-sw-btn ${isConfirm ? 'active' : ''}" data-voice-mode="confirm">Write Confirmation</button>
            </div>
            <div class="p-card" style="background:#FAF7EF;">
              <div style="font-size:0.68rem;color:#7A6E63;">Farmer Voice Input:</div>
              <div class="ur-text" dir="rtl" style="font-weight:700;font-size:0.86rem;">"حیدرآباد میں آج گندم کا ریٹ کیا ہے اور کل صبح اسپرے کا یاد دہانی لگا دو؟"</div>
            </div>
            ${
              !isConfirm
                ? `<div class="p-card p-card-mint">
                    <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:4px;">
                      <span class="p-chip">NumberGuard Verified</span>
                      <span style="font-size:0.68rem;color:#1B5E3A;">🔊 Auto-Speaking</span>
                    </div>
                    <div class="ur-text" dir="rtl" style="font-size:0.82rem;color:#13462B;">
                      حیدرآباد منڈی میں آج گندم کا ریکارڈ شدہ ریٹ 4,120 روپے فی من (40 کلو) ہے۔ موسم صبح 6 سے 10 بجے تک اسپرے کے لیے محفوظ ہے۔
                    </div>
                  </div>`
                : `<div class="p-card p-card-gold">
                    <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:4px;">
                      <strong>Confirm Action Before Saving</strong>
                      <span class="p-chip p-chip-gold">VoiceGate</span>
                    </div>
                    <div style="font-size:0.76rem;color:#5D5045;margin-bottom:8px;">
                      Create spray reminder: <strong>Wheat Fungicide</strong> · Tomorrow 6:30 AM (Safe window). Notifications at 18:00 tonight & 6:00 AM.
                    </div>
                    <div style="display:grid;grid-template-columns:1fr 1fr;gap:6px;">
                      <div style="text-align:center;padding:6px;border-radius:999px;background:#FFFFFF;border:1px solid #DDD4C4;font-weight:700;">Cancel</div>
                      <div style="text-align:center;padding:6px;border-radius:999px;background:#1B5E3A;color:#FFFFFF;font-weight:700;">Confirm Task</div>
                    </div>
                  </div>`
            }
          </div>
        `;
      },
    },
    scheduler: {
      badge: 'Screen 10 · Spray Scheduler & Notifications',
      title: 'Rain shifts your spray automatically—no wasted chemicals',
      desc: 'SpraySchedulerService binds every scheduled spray task to live weather forecasts in Asia/Karachi time. When rain or high wind arrives, tasks reschedule automatically to the next safe window (capped at 3 moves before flagging for review) with local device notifications.',
      bullets: [
        'Evening reminder at 18:00 the day before + morning alert 30 minutes prior',
        '3-move auto-reschedule guard stops endless delays and asks the farmer',
        'In-app Notification Center stores 50 latest spray, weather, and price alerts',
        'Boot-persisted local alarms (inexactAllowWhileIdle, zero invasive alarm perms)',
      ],
      guardNote: 'Device efficiency: Periodic background alerts run on WorkManager constraints when connected, scoped cleanly per signed-in UID.',
      renderDevice: () => `
        <div class="preview-appbar">
          <span>Spray Scheduler</span>
          <span class="p-chip">Asia/Karachi</span>
        </div>
        <div class="preview-body">
          <div class="p-card p-card-gold">
            <div style="display:flex;justify-content:space-between;align-items:center;">
              <strong>Auto-Rescheduled Task</strong>
              <span class="p-chip p-chip-coral">Moved 1/3</span>
            </div>
            <div style="font-size:0.74rem;color:#5D5045;margin-top:4px;">
              <strong>Wheat Leaf Rust Spray</strong> moved from 27 Dec to <strong>28 Dec · 6:00 AM</strong> due to forecasted rain showers.
            </div>
          </div>
          <div class="p-card">
            <div style="font-weight:700;margin-bottom:5px;">Scheduled Device Alerts</div>
            <div style="display:grid;gap:6px;font-size:0.74rem;color:#5D5045;">
              <div>🔔 <strong>6:00 PM tonight:</strong> Tomorrow spray reminder</div>
              <div>⏰ <strong>5:30 AM tomorrow:</strong> 30-min pre-window alert</div>
              <div>🌾 <strong>Notification Inbox:</strong> Scoped to farmer account</div>
            </div>
          </div>
        </div>
      `,
    },
    mandi: {
      badge: 'Screens 5–6 · Mandi Rates & Sell Advisor',
      title: 'Transparent grain market rates & rule-based Sell vs Hold checks',
      desc: 'Browse recorded crop rates across 10 major Pakistani cities ranked by Haversine distance from your farm. Tap between cities to inspect live price sparklines, exact recorded source/date metadata, and rule-based SellAdvisor guidance that pauses safely if prices go stale.',
      bullets: [
        'Covers Wheat, Rice, Cotton, Sugarcane, and Maize across 10 markets',
        'Every quote displays its recorded date and source (e.g., AMIS / Admin entry)',
        'Stale-price pause guard refuses to advise on outdated quotes',
        'Custom target-price alerts notify farmers when local rates cross thresholds',
      ],
      guardNote: 'Financial safety rule: AI is forbidden from making financial buy/sell calls—only deterministic SellAdvisor thresholds compute the verdict.',
      city: 'multan',
      renderDevice: function () {
        const CITIES = {
          multan: {
            name: 'Multan Ghalla Mandi',
            dist: '12 km away',
            price: 'Rs. 3,950',
            delta: '+Rs. 60 vs prev day',
            crop: 'Wheat (per 40 kg)',
            verdict: 'HOLD / MONITOR',
            source: 'AMIS Punjab · 26 Dec 2026',
            points: '0,38 35,34 70,35 105,28 140,22 175,25 210,14',
          },
          lahore: {
            name: 'Lahore Badami Bagh Mandi',
            dist: '310 km away',
            price: 'Rs. 4,080',
            delta: '+Rs. 90 vs prev day',
            crop: 'Wheat (per 40 kg)',
            verdict: 'SELL TARGET NEAR',
            source: 'AMIS Punjab · 26 Dec 2026',
            points: '0,40 35,36 70,30 105,26 140,20 175,16 210,10',
          },
          hyderabad: {
            name: 'Hyderabad Grain Market',
            dist: '580 km away',
            price: 'Rs. 4,120',
            delta: '+Rs. 110 vs prev day',
            crop: 'Wheat (per 40 kg)',
            verdict: 'TARGET REACHED',
            source: 'Admin Verified · 26 Dec 2026',
            points: '0,42 35,37 70,31 105,24 140,18 175,14 210,8',
          },
        };
        const d = CITIES[this.city] || CITIES.multan;
        return `
          <div class="preview-appbar">
            <span>Mandi & Sell Advisor</span>
            <span class="p-chip">${d.dist}</span>
          </div>
          <div class="preview-body">
            <div class="mini-switcher">
              <button type="button" class="mini-sw-btn ${this.city === 'multan' ? 'active' : ''}" data-mandi-city="multan">Multan</button>
              <button type="button" class="mini-sw-btn ${this.city === 'lahore' ? 'active' : ''}" data-mandi-city="lahore">Lahore</button>
              <button type="button" class="mini-sw-btn ${this.city === 'hyderabad' ? 'active' : ''}" data-mandi-city="hyderabad">Hyderabad</button>
            </div>
            <div class="p-card">
              <div style="font-size:0.72rem;color:#7A6E63;">${d.name} · ${d.crop}</div>
              <div style="display:flex;justify-content:space-between;align-items:baseline;margin:4px 0 8px;">
                <strong style="font-size:1.25rem;color:#1B5E3A;">${d.price}</strong>
                <span class="p-chip">${d.delta}</span>
              </div>
              <svg viewBox="0 0 215 48" style="width:100%;height:48px;overflow:visible;" aria-hidden="true">
                <polyline fill="none" stroke="#1B5E3A" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" points="${d.points}" />
                <circle cx="210" cy="${d.points.split(' ').pop().split(',')[1]}" r="4" fill="#E5981A" />
              </svg>
              <div style="font-size:0.68rem;color:#7A6E63;">Origin: ${d.source}</div>
            </div>
            <div class="p-card p-card-mint">
              <div style="display:flex;justify-content:space-between;align-items:center;">
                <strong>SellAdvisor Verdict</strong>
                <span class="p-chip">${d.verdict}</span>
              </div>
              <div style="font-size:0.72rem;color:#5D5045;margin-top:4px;">Fresh data check passed (< 48h). Rule-based price band evaluation active.</div>
            </div>
          </div>
        `;
      },
    },
    store: {
      badge: 'Screens 7–9 · Agri-Store & Pakistani Payments',
      title: '24 crop inputs, real product packs, and local JazzCash & EasyPaisa checkout',
      desc: 'From fungicides recommended by Crop Doctor to NPK and zinc micronutrients, farmers can browse verified products, check per-item ratings, get free shipping above Rs. 5,000, and check out cleanly using JazzCash, EasyPaisa, or Cash on Delivery.',
      bullets: [
        '24 curated fungicides, insecticides, herbicides, fertilizers, and seeds',
        'Verified Partner items transparently labeled alongside Sponsored placement tags',
        'Cart automatically unlocks free delivery on orders at or above Rs. 5,000',
        'Supports JazzCash, EasyPaisa transfer + WhatsApp receipt verification, and COD',
      ],
      guardNote: 'Checkout transparency: Orders display full shipping breakdown and clear MVP order-tracking statuses from confirmed to delivered.',
      renderDevice: () => `
        <div class="preview-appbar">
          <span>Agri-Store · 24 Items</span>
          <span class="p-chip">Free Ship Rs. 5k+</span>
        </div>
        <div class="preview-body">
          <div class="store-mini-grid">
            <div class="store-mini-item">
              <img src="assets/prod_propiconazole_25ec.webp" alt="Propiconazole 25% EC" />
              <div style="font-weight:700;font-size:0.72rem;line-height:1.25;">Propiconazole 25% EC</div>
              <div style="color:#1B5E3A;font-weight:700;font-size:0.74rem;margin-top:2px;">Rs. 1,450 · 250 ml</div>
            </div>
            <div class="store-mini-item">
              <img src="assets/prod_azoxy_difen_sc.webp" alt="Azoxystrobin + Difenoconazole SC" />
              <div style="font-weight:700;font-size:0.72rem;line-height:1.25;">Azoxy + Difen SC</div>
              <div style="color:#1B5E3A;font-weight:700;font-size:0.74rem;margin-top:2px;">Rs. 1,850 · 200 ml</div>
            </div>
            <div class="store-mini-item">
              <img src="assets/prod_tebuconazole_25ew.webp" alt="Tebuconazole 25% EW" />
              <div style="font-weight:700;font-size:0.72rem;line-height:1.25;">Tebuconazole 25% EW</div>
              <div style="color:#1B5E3A;font-weight:700;font-size:0.74rem;margin-top:2px;">Rs. 1,320 · 250 ml</div>
            </div>
            <div class="store-mini-item">
              <img src="assets/prod_sulfur_80wg.webp" alt="Wettable Sulfur 80% WG" />
              <div style="font-weight:700;font-size:0.72rem;line-height:1.25;">Wettable Sulfur 80%</div>
              <div style="color:#1B5E3A;font-weight:700;font-size:0.74rem;margin-top:2px;">Rs. 780 · 1 kg</div>
            </div>
          </div>
          <div class="p-card">
            <div style="font-weight:700;font-size:0.74rem;">Supported Pakistani Checkouts</div>
            <div class="pay-logos-row">
              <span class="pay-logo-pill"><img src="assets/jazzcash.png" alt="JazzCash" />JazzCash</span>
              <span class="pay-logo-pill"><img src="assets/easypaisa.jpg" alt="EasyPaisa" />EasyPaisa</span>
              <span class="pay-logo-pill">💵 COD</span>
            </div>
          </div>
        </div>
      `,
    },
  };

  let activeTab = 'home';

  function renderShowcase(tabKey) {
    const data = SHOWCASE_DATA[tabKey] || SHOWCASE_DATA.home;
    activeTab = tabKey;

    document.querySelectorAll('.tab-btn').forEach((btn) => {
      const isSelected = btn.getAttribute('data-tab') === tabKey;
      btn.classList.toggle('active', isSelected);
      btn.setAttribute('aria-selected', String(isSelected));
    });

    const badgeEl = document.getElementById('showcaseBadge');
    const titleEl = document.getElementById('showcaseTitle');
    const descEl = document.getElementById('showcaseDesc');
    const bulletsEl = document.getElementById('showcaseBullets');
    const guardEl = document.getElementById('showcaseGuard');
    const deviceEl = document.getElementById('showcaseDevice');

    if (badgeEl) badgeEl.textContent = data.badge;
    if (titleEl) titleEl.textContent = data.title;
    if (descEl) descEl.textContent = data.desc;
    if (guardEl) guardEl.textContent = data.guardNote;

    if (bulletsEl) {
      bulletsEl.innerHTML = data.bullets
        .map(
          (item) =>
            `<li><span class="spec-check" aria-hidden="true">✓</span><span>${item}</span></li>`
        )
        .join('');
    }

    if (deviceEl) {
      deviceEl.innerHTML = data.renderDevice();
    }
  }

  function applyLanguage(lang) {
    const t = I18N[lang] || I18N.en;

    document.querySelectorAll('.lang-btn').forEach((btn) => {
      btn.classList.toggle('active', btn.getAttribute('data-lang') === lang);
    });

    // Apply direction cleanly to localized reading blocks while keeping overall grid layout stable
    const heroCopy = document.getElementById('heroCopyCol');
    const phoneScreen = document.getElementById('heroPhoneScreen');
    const sectionHeads = document.querySelectorAll('.section-head');
    [heroCopy, phoneScreen, ...sectionHeads].forEach((el) => {
      if (!el) return;
      el.setAttribute('dir', t.dir);
      el.classList.toggle('ur-text', t.isUrdu);
    });

    document.querySelectorAll('[data-i18n]').forEach((el) => {
      const key = el.getAttribute('data-i18n');
      if (t[key] !== undefined) {
        el.textContent = t[key];
      }
    });

    document.querySelectorAll('[data-i18n-html]').forEach((el) => {
      const key = el.getAttribute('data-i18n-html');
      if (t[key] !== undefined) {
        el.innerHTML = t[key];
      }
    });
  }

  function initEvents() {
    // Language switcher
    document.querySelectorAll('.lang-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        applyLanguage(btn.getAttribute('data-lang'));
      });
    });

    // Showcase tab switcher
    document.querySelectorAll('.tab-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        renderShowcase(btn.getAttribute('data-tab'));
      });
    });

    // Delegated sub-controls inside preview device (voice mode & mandi cities)
    const deviceEl = document.getElementById('showcaseDevice');
    if (deviceEl) {
      deviceEl.addEventListener('click', (e) => {
        const voiceBtn = e.target.closest('[data-voice-mode]');
        if (voiceBtn) {
          SHOWCASE_DATA.voice.state = voiceBtn.getAttribute('data-voice-mode');
          renderShowcase('voice');
          return;
        }
        const cityBtn = e.target.closest('[data-mandi-city]');
        if (cityBtn) {
          SHOWCASE_DATA.mandi.city = cityBtn.getAttribute('data-mandi-city');
          renderShowcase('mandi');
        }
      });
    }

    // Mobile drawer menu
    const menuBtn = document.getElementById('mobileMenuBtn');
    const navLinks = document.getElementById('navLinks');
    if (menuBtn && navLinks) {
      menuBtn.addEventListener('click', () => {
        const open = navLinks.classList.toggle('mobile-open');
        menuBtn.setAttribute('aria-expanded', String(open));
      });
      navLinks.querySelectorAll('a').forEach((link) => {
        link.addEventListener('click', () => {
          navLinks.classList.remove('mobile-open');
          menuBtn.setAttribute('aria-expanded', 'false');
        });
      });
    }

    // FAQ accordion
    document.querySelectorAll('.faq-q').forEach((btn) => {
      btn.addEventListener('click', () => {
        const item = btn.closest('.faq-item');
        if (!item) return;
        const willOpen = !item.classList.contains('open');
        document.querySelectorAll('.faq-item').forEach((el) => {
          el.classList.remove('open');
          const q = el.querySelector('.faq-q');
          if (q) q.setAttribute('aria-expanded', 'false');
        });
        if (willOpen) {
          item.classList.add('open');
          btn.setAttribute('aria-expanded', 'true');
        }
      });
    });

    // APK Modal controls
    const modal = document.getElementById('apkModal');
    const openTriggers = document.querySelectorAll('[data-open-apk-modal]');
    const closeBtn = document.getElementById('modalCloseBtn');

    function openModal() {
      if (!modal) return;
      modal.classList.add('open');
      modal.setAttribute('aria-hidden', 'false');
    }

    function closeModal() {
      if (!modal) return;
      modal.classList.remove('open');
      modal.setAttribute('aria-hidden', 'true');
    }

    openTriggers.forEach((btn) => btn.addEventListener('click', openModal));
    if (closeBtn) closeBtn.addEventListener('click', closeModal);
    if (modal) {
      modal.addEventListener('click', (e) => {
        if (e.target === modal) closeModal();
      });
    }
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && modal && modal.classList.contains('open')) {
        closeModal();
      }
    });

    // Smooth scroll-reveal with full reduced-motion safety
    const revealEls = document.querySelectorAll('.reveal');
    if ('IntersectionObserver' in window) {
      const obs = new IntersectionObserver(
        (entries) => {
          entries.forEach((entry) => {
            if (entry.isIntersecting) {
              entry.target.classList.add('visible');
              obs.unobserve(entry.target);
            }
          });
        },
        { threshold: 0.08, rootMargin: '0px 0px -30px 0px' }
      );
      revealEls.forEach((el) => obs.observe(el));
    } else {
      revealEls.forEach((el) => el.classList.add('visible'));
    }
  }

  document.addEventListener('DOMContentLoaded', () => {
    renderShowcase(activeTab);
    applyLanguage('en');
    initEvents();
  });
})();
