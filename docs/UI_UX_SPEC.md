# 🎨 UI_UX_SPEC.md — Light Figma Design System & Dual-Skin Cockpit HUD

> **Design System:** Light Figma Material 3 Theme (`AppTheme.lightTheme`, `AppColors`) + Dual-Skin Telemetry Cluster (`CockpitClusterView` & `CockpitHudPage`)  
> **Typography:** `Inter` via `google_fonts` (`GoogleFonts.interTextTheme()`)  
> **Localization:** Bilingual Arabic (`ar`, RTL) & English (`en`, LTR) via `flutter gen-l10n`

---

## 1. Visual Color Tokens (`lib/core/constants/app_colors.dart`)

| Token | Hex | Role |
|---|---|---|
| `surfaceLight` | `#F8FAFC` | Primary scaffold background across app tabs & inner flows |
| `Colors.white` | `#FFFFFF` | Cards, bottom nav bar, home cockpit card container |
| `surfaceMuted` | `#F1F5F9` | Subtle grouped containers and input backgrounds |
| `borderLight` | `#E2E8F0` | Standard hairline dividers & card strokes |
| `borderBlue` | `#D9E2F0` | Accent border on interactive diagnostic/home cards |
| `brandPrimary` | `#114AA6` | Primary interactive brand accents & highlights |
| `brandMedium` | `#003FB8` | ElevatedButton fills & active focus controls |
| `brandDark` | `#002264` | Secondary dark brand surfaces & active pills |
| `headerTop` / `headerBottom` | `#000C24` ➔ `#002F8A` | `CurvedPageHeader` top gradient & Home header backdrop |
| `textPrimary` | `#0F172A` | Primary body headings & metric readouts |
| `textSecondary` | `#64748B` | Supporting subtitles & metadata |
| `successGreen` / `successMint` | `#16A34A` / `#1FC16B` | Normal system health & clear scan checks |
| `warningAmber` | `#F59E0B` | Elevated caution thresholds (thermal/fuel trim warnings) |
| `errorRed` | `#DC2626` | Critical fault severity, overheating >115°C, offline error alerts |

---

## 2. Navigation Architecture & Route Map (`AppRoutes`)

The main authenticated shell (`HomePage`) presents 5 core navigation destinations via `CurvedBottomNavBar` plus dedicated full-screen routes in `app_router.dart`:
1. **Home (`/home`):** `HomeHeader`, `CockpitClusterView` (pearl-white light cluster skin `assets/images/cockpit_cluster_skin_light.png` inside `#FFFFFF` card, clickable to launch `/cockpit-hud`), `SystemHealthCard` (light-blue gradient health status card), `LiveTelemetrySection`, and `ActiveWorkshopCard`.
2. **Activity (`/activity`):** `ActivityHistoryPage` displaying chronological scan & repair records.
3. **Diagnose (`/pre-check` ➔ `/scan` ➔ `/report-summary` & `/report-causes`):** Stepwise pre-check (`DiagnosisStepPrecheck`), active scanning animation (`DiagnosisStepScanning`), completed summary (`DiagnosisStepCompleted`), live sensor monitor (`LiveDataPage`), and epistemic cause breakdown (`ReportCausesPage`).
4. **Centers (`/service-centers-list` & `/service-centers-map`):** `ServiceCentersPage` with map/list toggle, `CenterDetailsPage`, `BookAppointmentPage`, and `BookingConfirmPage`.
5. **Profile (`/profile`):** `ProfilePage` linking to `EditProfilePage`, `MyVehiclePage` (`/my-vehicle`, `/add-vehicle`, `/edit-vehicle`), `MyDevicePage` (`/my-device` — BLE ESP32 pairing + scenario simulation controls), `NotificationsPage`, `HelpSupportPage`, `PrivacyDataPage`, and `LanguageUnitsPage`.

---

## 3. Dual-Skin Cockpit HUD (`CockpitClusterView` & `CockpitHudPage`)
- **Home Card Skin:** `AppAssets` light pearl-white cluster (`assets/images/cockpit_cluster_skin_light.png`) with animated RPM & Speed needles aligned inside crisp `#FFFFFF` elevation geometry.
- **Fullscreen Night HUD (`/cockpit-hud`):** Dark carbon skin (`assets/images/cockpit_cluster_skin.png`) optimized for low-glare cabin driving views, digital coolant/battery readouts, and instant alert indicators.

---

## 4. Safety & Offline UX Mandates
- **System Overlays:** Native OS status bar and gesture navigation are preserved via `SafeArea`; no Figma mockup status bars.
- **Epistemic Clarity:** Sensor telemetry (`MeasuredEvidence`, `RuleEngine`) and AI hypotheses (`AiAnalyzeResponse`) remain visually separated. `AiInferenceBadge` renders ONLY when AI inference succeeded online; when offline, an explicit warning card informs the user that only local DTCs + safety rules are shown and provides a Retry button.
