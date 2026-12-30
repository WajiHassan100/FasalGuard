/* FasalGuard Sunlit AgriTech Showcase — Interactivity & Guardrail Simulator */
(() => {
  'use strict';

  const I18N = {
    en: {
      dir: 'ltr',
      isUrdu: false,
      navSim: 'AI Simulator',
      navCycle: 'Farmer Loop',
      navGallery: 'Screen Explorer',
      navStore: 'Agri-Store',
      navPricing: 'Plans',
      navCta: 'Download APK',
      heroBadge: 'Offline-First Android App · EN / اردو / Roman Urdu',
      heroTitle: 'AI Crop Advice Backed by <span class="em-span">Real Farm Rules.</span>',
      heroLead:
        'FasalGuard helps Pakistani smallholders scan leaf diseases, hear guidance in natural Urdu voice, time safe sprays around Open-Meteo weather, check 10-city mandi rates, and confirm inputs before spending a rupee.',
      ctaPrimary: 'Download Android APK (v1.0)',
      ctaSecondary: 'Try Guardrail Simulator',
    },
    ur: {
      dir: 'rtl',
      isUrdu: true,
      navSim: 'حفاظتی سیمولیٹر',
      navCycle: 'طریقہ کار',
      navGallery: 'ایپ اسکرینز',
      navStore: 'ایگری اسٹور',
      navPricing: 'پلانز',
      navCta: 'APK حاصل کریں',
      heroBadge: 'آف لائن اینڈرائیڈ ایپ · انگریزی / اردو / رومن',
      heroTitle: 'مستند زرعی اصولوں پر مبنی <span class="em-span">فصل مشیر</span>',
      heroLead:
        'فصل گارڈ پاکستانی کسانوں کو پتے کی بیماری پہچاننے، اردو آواز میں رہنمائی لینے، موسم کے مطابق محفوظ اسپرے شیڈول بنانے اور منڈی کے نرخ دیکھنے میں مدد دیتا ہے — ہر حساب مستند اصولوں کے تحت۔',
      ctaPrimary: 'اینڈرائیڈ APK ڈاؤن لوڈ کریں',
      ctaSecondary: 'AI حفاظتی سسٹم آزمائیں',
    },
    ur_Latn: {
      dir: 'ltr',
      isUrdu: false,
      navSim: 'AI Simulator',
      navCycle: 'Farmer Loop',
      navGallery: 'App Screens',
      navStore: 'Agri-Store',
      navPricing: 'Plans',
      navCta: 'Download APK',
      heroBadge: 'Offline-First Android App · EN / Urdu / Roman',
      heroTitle: 'Pakkay Zarai Rules Par Mabni <span class="em-span">Fasal Mashwara.</span>',
      heroLead:
        'FasalGuard Pakistani kisanon ko patte ki bimari pehchanne, Urdu aawaz mein madad lene, Open-Meteo mausam ke mutabiq mehfooz spray plan karne aur 10-city mandi rate dekhne mein madad deta hai.',
      ctaPrimary: 'Android APK Download Karein',
      ctaSecondary: 'Guardrail Simulator Azmayein',
    },
  };

  const HERO_STAGES = {
    weather: {
      src: 'assets/screens/home_en.webp',
      alt: 'Home Dashboard Weather Screen',
      c1k: 'Open-Meteo · Multan',
      c1t: 'Safe Spray: 6:00 AM – 10:00 AM',
      c1s: 'Wind 7 km/h · Temp 24°C · Rain 5% (6h offline cache ready).',
      c2k: 'Today’s Focus Rule',
      c2t: 'Tuesday Rain Watch (80%)',
      c2s: 'Advisory card surfaces the #1 priority before anything else.',
    },
    urdu: {
      src: 'assets/screens/home_ur.webp',
      alt: 'Urdu RTL Home Dashboard',
      c1k: 'Noto Naskh Arabic RTL',
      c1t: 'مکمل اردو دائیں سے بائیں لے آؤٹ',
      c1s: 'Verified zero-overflow across 1.3× font scale & compact phones.',
      c2k: 'Voice Pipeline',
      c2t: '2.0s SilenceDetector',
      c2s: 'Tolerates natural pauses while speaking in Urdu or Punjabi mix.',
    },
    doctor: {
      src: 'assets/screens/diagnosis.webp',
      alt: 'Crop Doctor Diagnosis Result',
      c1k: 'Closed-Set Vision',
      c1t: 'Wheat Leaf Rust · 91% Conf.',
      c1s: 'AI cannot invent unlisted diseases or write arbitrary prescriptions.',
      c2k: 'DosagePlanner Math',
      c2t: '1,200 ml + 600 L for 6 Acres',
      c2s: 'Exact ml/acre multiplied by saved land size from farm profile.',
    },
    mandi: {
      src: 'assets/screens/sell_advisor.webp',
      alt: 'Deterministic Sell Advisor',
      c1k: 'SellAdvisor Rules',
      c1t: 'Verdict: HOLD (+0.7%/day)',
      c1s: 'Rs. 285 below Rs. 4,000 target while 7-day slope is rising.',
      c2k: '3-Day Staleness Guard',
      c2t: 'Honest Origin Metadata',
      c2s: 'Quotes > 3 Karachi days old pause verdicts instead of guessing.',
    },
  };

  const SIM_SCENARIOS = {
    rain: {
      img: 'assets/screens/scheduler.webp',
      caption: 'SpraySchedulerScreen — Rain auto-reschedule active',
      steps: [
        { tag: 'TRIGGER', guard: false, text: 'Weather refresh detects 80% rain & 22 km/h wind on planned Tuesday task.' },
        { tag: 'RULE', guard: true, text: 'SprayAdvisor rejects Tuesday & scans next safe 6:00–10:00 AM window (3-move cap enforced).' },
        { tag: 'SYNC', guard: false, text: 'Task updates to Wednesday 6:00 AM; local 18:00 & 5:30 AM reminders re-synced.' },
        { tag: 'NOTIFY', guard: false, text: 'One batched alert lands in Notification Center (/notifications) with old & new dates.' },
      ],
    },
    rust: {
      img: 'assets/screens/diagnosis.webp',
      caption: 'DiagnosisResultScreen — Guarded dosage & cart staging',
      steps: [
        { tag: 'VISION', guard: false, text: 'Gemini Vision maps leaf photo strictly within 13 catalogued diseases -> wheat_leaf_rust (91%).' },
        { tag: 'TOOL', guard: true, text: 'DiagnosisRules & TreatmentDatabase supply verified Propiconazole 25% EC (200 ml/acre).' },
        { tag: 'MATH', guard: true, text: 'DosagePlanner calculates 6 acres × 200 ml = 1,200 ml medicine + 600 L water.' },
        { tag: 'CART', guard: false, text: 'Product staged in Cart with "Added by agent — Review before ordering" notice.' },
      ],
    },
    voice: {
      img: 'assets/screens/voice.webp',
      caption: 'VoiceAssistantScreen — Confirmation card protects writes',
      steps: [
        { tag: 'AUDIO', guard: false, text: '16 kHz mono capture pauses gracefully across a 2.0s breathing gap via SilenceDetector.' },
        { tag: 'GUARD', guard: true, text: 'NumberGuard confirms spoken target Rs. 4,000 matches validated tool bounds.' },
        { tag: 'GATE', guard: true, text: 'VoiceConfirmationGate intercepts propose_price_alert & renders Confirm / Cancel card.' },
        { tag: 'TTS', guard: false, text: 'On farmer tap Confirm, alert persists to Firestore and Gemini TTS reads confirmation.' },
      ],
    },
    stale: {
      img: 'assets/screens/sell_advisor.webp',
      caption: 'SellAdvisorScreen — Deterministic threshold & freshness guard',
      steps: [
        { tag: 'FETCH', guard: false, text: 'FirestoreMandiRepository checks Multan Wheat entries sorted by Asia/Karachi date.' },
        { tag: 'GUARD', guard: true, text: 'SellRules verifies age <= 3 Karachi days. Older quotes force "No conclusion (stale data)".' },
        { tag: 'ADVICE', guard: true, text: 'Fresh quote Rs. 3,715 vs target Rs. 4,000 (+0.7%/day trend) -> Rule verdict: HOLD.' },
        { tag: 'HONESTY', guard: false, text: 'UI displays source origin badge and date transparently alongside nearby markets.' },
      ],
    },
  };

  const GALLERY_GROUPS = {
    onboarding: [
      { src: 'assets/screens/language.webp', title: 'Language Onboarding', sub: 'Urdu RTL, Roman Urdu, or English' },
      { src: 'assets/screens/login.webp', title: 'Google Sign-In / Guest', sub: 'Cloud backup with instant guest path' },
      { src: 'assets/screens/farm_setup.webp', title: 'Farm Profile Setup', sub: 'District, land acres & active crops' },
    ],
    ai: [
      { src: 'assets/screens/crop_doctor.webp', title: 'Crop Doctor Scanner', sub: '5 free scans/month quota + frame guide' },
      { src: 'assets/screens/diagnosis.webp', title: 'Diagnosis & Treatment', sub: 'Confidence meter, dosage & trace' },
      { src: 'assets/screens/voice.webp', title: 'Voice Kisan Assistant', sub: '2.0s pause capture & typed fallback' },
    ],
    mandi: [
      { src: 'assets/screens/home_ur.webp', title: 'Urdu RTL Dashboard', sub: 'Mirrored weather hero & spray banner' },
      { src: 'assets/screens/scheduler.webp', title: 'Smart Spray Scheduler', sub: '7-day forecast strip & acre dosage' },
      { src: 'assets/screens/mandi.webp', title: 'Mandi Rates & Chart', sub: '10 Pakistani grain markets by distance' },
    ],
    store: [
      { src: 'assets/screens/store.webp', title: 'Agri-Store Catalog', sub: '24 inputs with partner honesty tags' },
      { src: 'assets/screens/cart_pay.webp', title: 'Cart & Local Wallets', sub: 'COD, JazzCash & EasyPaisa WhatsApp flow' },
      { src: 'assets/screens/about_data.webp', title: 'About App Data', sub: 'Live vs sample state per subsystem' },
    ],
  };

  function applyLanguage(lang) {
    const t = I18N[lang] || I18N.en;
    document.querySelectorAll('.lang-btn').forEach((b) => {
      b.classList.toggle('active', b.getAttribute('data-lang') === lang);
    });
    const heroCol = document.getElementById('heroCopyCol');
    if (heroCol) {
      heroCol.setAttribute('dir', t.dir);
      heroCol.classList.toggle('ur-text', t.isUrdu);
    }
    document.querySelectorAll('[data-i18n]').forEach((el) => {
      const key = el.getAttribute('data-i18n');
      if (t[key] !== undefined) el.textContent = t[key];
    });
    document.querySelectorAll('[data-i18n-html]').forEach((el) => {
      const key = el.getAttribute('data-i18n-html');
      if (t[key] !== undefined) el.innerHTML = t[key];
    });
  }

  function renderHeroStage(key) {
    const data = HERO_STAGES[key] || HERO_STAGES.weather;
    document.querySelectorAll('.stage-tab').forEach((btn) => {
      btn.classList.toggle('active', btn.getAttribute('data-stage') === key);
    });
    const img = document.getElementById('heroStageImg');
    if (img) {
      img.src = data.src;
      img.alt = data.alt;
    }
    const set = (id, v) => {
      const el = document.getElementById(id);
      if (el) el.textContent = v;
    };
    set('tele1K', data.c1k);
    set('tele1T', data.c1t);
    set('tele1S', data.c1s);
    set('tele2K', data.c2k);
    set('tele2T', data.c2t);
    set('tele2S', data.c2s);
  }

  function renderSimulator(key) {
    const sim = SIM_SCENARIOS[key] || SIM_SCENARIOS.rain;
    document.querySelectorAll('.sim-btn').forEach((btn) => {
      btn.classList.toggle('active', btn.getAttribute('data-sim') === key);
    });
    const list = document.getElementById('tracePanel');
    if (list) {
      list.innerHTML = sim.steps
        .map(
          (st, idx) =>
            `<div class="trace-step" style="animation-delay:${idx * 65}ms">
              <span class="trace-tag ${st.guard ? 'guard' : ''}">${st.tag}</span>
              <span>${st.text}</span>
            </div>`
        )
        .join('');
    }
    const img = document.getElementById('simScreenImg');
    const cap = document.getElementById('simScreenCap');
    if (img) img.src = sim.img;
    if (cap) cap.textContent = sim.caption;
  }

  function renderGallery(group) {
    const items = GALLERY_GROUPS[group] || GALLERY_GROUPS.onboarding;
    document.querySelectorAll('.gal-tab').forEach((btn) => {
      btn.classList.toggle('active', btn.getAttribute('data-gal') === group);
    });
    const grid = document.getElementById('galleryGrid');
    if (!grid) return;
    grid.innerHTML = items
      .map(
        (it) =>
          `<div class="screen-card" data-lightbox-src="${it.src}" data-lightbox-title="${it.title}" role="button" tabindex="0">
            <div class="screen-card-phone">
              <img src="${it.src}" alt="${it.title}" loading="lazy" />
            </div>
            <h4>${it.title}</h4>
            <p>${it.sub}</p>
          </div>`
      )
      .join('');
  }

  function initMotes() {
    const host = document.getElementById('heroMotes');
    if (!host) return;
    const frag = document.createDocumentFragment();
    for (let i = 0; i < 16; i++) {
      const m = document.createElement('span');
      m.className = 'leaf-mote';
      const sz = 6 + (i % 4) * 3;
      m.style.width = `${sz}px`;
      m.style.height = `${sz * 1.3}px`;
      m.style.left = `${(i * 6.3 + 5) % 94}%`;
      m.style.top = `${(i * 11.7 + 8) % 88}%`;
      m.style.setProperty('--dur', `${9 + (i % 5) * 1.8}s`);
      m.style.setProperty('--dx', `${(i % 2 === 0 ? 1 : -1) * (12 + (i % 4) * 4)}px`);
      m.style.setProperty('--dy', `${-(16 + (i % 4) * 6)}px`);
      frag.appendChild(m);
    }
    host.appendChild(frag);
  }

  function initScrollAndTheme() {
    const bar = document.getElementById('scrollProgress');
    const links = Array.from(document.querySelectorAll('.nav-links a[href^="#"]'));
    const secs = links.map((l) => document.querySelector(l.getAttribute('href'))).filter(Boolean);

    function onScroll() {
      const max = document.documentElement.scrollHeight - window.innerHeight;
      if (bar && max > 0) {
        bar.style.width = `${Math.min(100, Math.max(0, (window.scrollY / max) * 100))}%`;
      }
      const mark = window.scrollY + 140;
      let currentId = '';
      for (const s of secs) {
        if (s.offsetTop <= mark) currentId = s.id;
      }
      links.forEach((l) => l.classList.toggle('active', l.getAttribute('href') === `#${currentId}`));
    }
    window.addEventListener('scroll', onScroll, { passive: true });
    onScroll();

    const themeBtn = document.getElementById('themeToggleBtn');
    const syncThemeIcon = () => {
      if (!themeBtn) return;
      const dark = document.documentElement.getAttribute('data-theme') === 'dark';
      themeBtn.textContent = dark ? '☀️' : '🌙';
    };
    syncThemeIcon();
    themeBtn?.addEventListener('click', () => {
      const isDark = document.documentElement.getAttribute('data-theme') === 'dark';
      if (isDark) document.documentElement.removeAttribute('data-theme');
      else document.documentElement.setAttribute('data-theme', 'dark');
      syncThemeIcon();
    });

    const reveals = document.querySelectorAll('.reveal');
    if ('IntersectionObserver' in window) {
      const obs = new IntersectionObserver(
        (entries) => {
          entries.forEach((e) => {
            if (e.isIntersecting) {
              e.target.classList.add('visible');
              obs.unobserve(e.target);
            }
          });
        },
        { threshold: 0.08, rootMargin: '0px 0px -24px 0px' }
      );
      reveals.forEach((r) => obs.observe(r));
    } else {
      reveals.forEach((r) => r.classList.add('visible'));
    }
  }

  function initEvents() {
    document.querySelectorAll('.lang-btn').forEach((btn) => {
      btn.addEventListener('click', () => applyLanguage(btn.getAttribute('data-lang')));
    });
    document.querySelectorAll('.stage-tab').forEach((btn) => {
      btn.addEventListener('click', () => renderHeroStage(btn.getAttribute('data-stage')));
    });
    document.querySelectorAll('.sim-btn').forEach((btn) => {
      btn.addEventListener('click', () => renderSimulator(btn.getAttribute('data-sim')));
    });
    document.querySelectorAll('.gal-tab').forEach((btn) => {
      btn.addEventListener('click', () => renderGallery(btn.getAttribute('data-gal')));
    });

    const menuBtn = document.getElementById('mobileMenuBtn');
    const drawer = document.getElementById('mobileDrawer');
    menuBtn?.addEventListener('click', () => {
      const open = drawer?.classList.toggle('open');
      menuBtn.setAttribute('aria-expanded', String(Boolean(open)));
    });
    drawer?.querySelectorAll('a').forEach((a) => {
      a.addEventListener('click', () => {
        drawer.classList.remove('open');
        menuBtn?.setAttribute('aria-expanded', 'false');
      });
    });

    document.querySelectorAll('.faq-q').forEach((btn) => {
      btn.addEventListener('click', () => {
        const item = btn.closest('.faq-item');
        if (!item) return;
        const willOpen = !item.classList.contains('open');
        document.querySelectorAll('.faq-item').forEach((el) => {
          el.classList.remove('open');
          el.querySelector('.faq-q')?.setAttribute('aria-expanded', 'false');
        });
        if (willOpen) {
          item.classList.add('open');
          btn.setAttribute('aria-expanded', 'true');
        }
      });
    });

    // Lightbox modal for Screen Gallery
    const lbModal = document.getElementById('lightboxModal');
    const lbImg = document.getElementById('lbImg');
    const lbTitle = document.getElementById('lbTitle');
    const closeLb = () => {
      lbModal?.classList.remove('open');
      lbModal?.setAttribute('aria-hidden', 'true');
    };
    document.getElementById('galleryGrid')?.addEventListener('click', (e) => {
      const card = e.target.closest('[data-lightbox-src]');
      if (!card) return;
      if (lbImg) lbImg.src = card.getAttribute('data-lightbox-src');
      if (lbTitle) lbTitle.textContent = card.getAttribute('data-lightbox-title') || '';
      lbModal?.classList.add('open');
      lbModal?.setAttribute('aria-hidden', 'false');
    });
    document.getElementById('lbCloseBtn')?.addEventListener('click', closeLb);
    lbModal?.addEventListener('click', (e) => {
      if (e.target === lbModal) closeLb();
    });

    // APK modal
    const apkModal = document.getElementById('apkModal');
    const closeApk = () => {
      apkModal?.classList.remove('open');
      apkModal?.setAttribute('aria-hidden', 'true');
    };
    document.querySelectorAll('[data-open-apk-modal]').forEach((btn) => {
      btn.addEventListener('click', () => {
        apkModal?.classList.add('open');
        apkModal?.setAttribute('aria-hidden', 'false');
      });
    });
    document.getElementById('modalCloseBtn')?.addEventListener('click', closeApk);
    apkModal?.addEventListener('click', (e) => {
      if (e.target === apkModal) closeApk();
    });
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') {
        closeApk();
        closeLb();
      }
    });
  }

  document.addEventListener('DOMContentLoaded', () => {
    initMotes();
    initScrollAndTheme();
    initEvents();
    applyLanguage('en');
    renderHeroStage('weather');
    renderSimulator('rain');
    renderGallery('onboarding');
  });
})();
