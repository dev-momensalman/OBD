> [!WARNING]
> **DEMO & PROTOTYPE ONLY — NOT THE FINAL PRODUCT | نسخة تجريبية (Demo) وبروتوتايب فقط وليس المنتج النهائي**
>
> This application is currently a **Demo and Working Prototype only** and is **NOT the final production product**. It is intended strictly for demonstration, simulation, and technical evaluation while full backend integration and production hardening remain in progress.
>
> **هذا التطبيق عبارة عن ديمو (Demo) ونموذج أولي (Prototype) فقط وليس البرودكت / المنتج النهائي.**

<div align="center">

<img src="assets/images/splash_logo_4x.png" width="260" alt="OBD Vehicle Diagnostics Logo" />

# 🚗 OBD Vehicle Diagnostics
### تطبيق تشخيص أعطال ومراقبة صحة المركبات (Android APK)

<br/>

[![Download APK](https://img.shields.io/badge/⬇️%20Download%20APK-v1.0.0%20(68.8%20MB)-0B5ED7?style=for-the-badge&logo=android&logoColor=white)](https://raw.githubusercontent.com/dev-momensalman/OBD/release/app-release.apk)
[![Release Branch](https://img.shields.io/badge/Release%20Build-v1.0.0-22c55e?style=for-the-badge&logo=github&logoColor=white)](https://github.com/dev-momensalman/OBD/tree/release)

<br/>

---

### 📱 مسح وتحميل مباشر عبر الهاتف (Scan to Download)

<img src="assets/images/qr_download_apk.png" width="250" alt="QR Code - Scan to Download APK" />

<p><b>وجّه كاميرا هاتفك نحو الـ QR Code لبدء تحميل ملف الـ APK فوراً</b><br/>
<sub><i>Point your mobile camera to instantly download the APK file</i></sub></p>

---

### 📦 بيانات حزمة التطبيق (Release Details)

| البند / Item | التفاصيل / Details |
| :--- | :--- |
| **اسم الملف / File Name** | `app-release.apk` |
| **الإصدار / Version** | `v1.0.0 (Build 1)` |
| **الحجم / File Size** | `68.8 MB` |
| **نظام التشغيل / OS** | Android 8.0 (API 26) فما فوق |
| **رابط التحميل المباشر** | [🔗 اضغط هنا للتحميل المباشر (Direct Download)](https://raw.githubusercontent.com/dev-momensalman/OBD/release/app-release.apk) |

---

### ⚙️ خطوات التثبيت (Installation Steps)
1. حمّل ملف الـ **APK** عبر الرابط أعلاه أو عبر مسح الـ **QR Code**.
2. افتح الملف واضغط **تثبيت (Install)** (إذا طُلب منك، فعّل خيار *السماح بالتثبيت من مصادر غير معروفة*).

---

## 🛠️ Developer Setup & Architecture Guide

| Component | Implementation |
|---|---|
| **App Architecture** | Flutter (Dart 3.9+) • Feature-First Clean Architecture • `Cubit` (`flutter_bloc`) • `get_it` • `Result<S, F>` |
| **Cloud Backend** | Supabase Direct (`Auth` + `PostgREST` + `Storage`) — see [DATABASE_SCHEMA.md](docs/DATABASE_SCHEMA.md) |
| **Hybrid AI Engine** | Cloud microservice on Vercel (`obd-ai-engine.vercel.app`: `/api/health`, `/api/scenarios`, `/api/analyze`) + Edge `RuleEngine` — see [API_SPEC.md](docs/API_SPEC.md) |
| **Hardware Protocol** | Dual-mode `IObdRepository`: **ESP32 BLE Custom JSON** over GATT Service `0000FFE0` (`FFE1`/`FFE2`/`FFE3`) & `MockObdDataSource` simulator |
| **Design System** | Light Figma Theme (`Plus Jakarta Sans` / `Cairo`) + Dual-Skin HUD (`CockpitClusterView` light skin & `CockpitHudPage` dark night skin) |

### Local Run & Verification
```bash
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
```

> **Note:** Runtime configuration is injected via `--dart-define` for `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `AI_ENGINE_BASE_URL`, `USE_REAL_AUTH`, and `USE_REAL_AI` — see [DEPLOYMENT.md](docs/DEPLOYMENT.md) and [AGENTS.md](AGENTS.md). Dual-mode BLE/Simulator switching is managed at runtime via `IObdRepository` and `MyDevicePage`.

<br/>

<sub>Crafted with ❤️ by <a href="https://github.com/dev-momensalman">@dev-momensalman</a></sub>

</div>
