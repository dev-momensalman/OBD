# 🏛️ ARCHITECTURE.md — Flutter Feature-First Clean Architecture Blueprint

> **Framework:** Flutter (Dart 3.9+) • **State Management:** `flutter_bloc` (`Cubit`) • **DI:** `get_it`  
> **Pattern:** Feature-First Clean Architecture (`domain` / `data` / `presentation`) + Strict `Result<S, F>`

---

## 1. Layer Separation & Dependency Rules

```
Presentation Layer (Pages / Widgets / Cubits)
        │ depends on
        ▼
Domain Layer (Entities / Repositories / Services / UseCases) — Pure Dart, Zero Flutter/Supabase/BLE imports
        ▲ implements
        │
Data Layer (Supabase / Vercel AI / ESP32 BLE FFE0 / Mock DataSources & Models)
```

---

## 2. Actual Directory Structure (`lib/`)

```text
lib/
├── main.dart
├── injection_container.dart                  # get_it Service Locator & runtime mode toggles
├── l10n/                                     # Arabic (app_ar.arb) & English (app_en.arb) localizations
├── core/
│   ├── config/
│   │   └── app_env.dart                      # SUPABASE_URL, SUPABASE_ANON_KEY, AI_ENGINE_BASE_URL, USE_REAL_AUTH, USE_REAL_AI
│   ├── constants/
│   │   ├── app_assets.dart                   # Cluster skins, branding assets, QR artwork
│   │   ├── app_colors.dart                   # Light Figma palette + brand blues + semantic status tokens
│   │   ├── app_router.dart                   # Named route generator & arguments handling
│   │   ├── app_routes.dart                   # Declarative route constants (/home, /cockpit-hud, /live-data, ...)
│   │   └── obd_constants.dart                # ESP32 GATT UUIDs (0000FFE0 / FFE1 / FFE2 / FFE3) & PID tables
│   ├── errors/
│   │   ├── exceptions.dart                   # Transport, protocol, and server exceptions
│   │   └── failures.dart                     # Equatable Failure hierarchy (BluetoothFailure, ServerFailure, ...)
│   ├── network/
│   │   └── ai_engine_client.dart             # Dio REST client for Vercel AI Engine (/api/health, /api/scenarios, /api/analyze)
│   ├── services/
│   │   └── app_preferences.dart              # SharedPreferences persistence wrapper
│   ├── theme/
│   │   └── app_theme.dart                    # Light Material 3 theme using GoogleFonts.interTextTheme
│   ├── utils/
│   │   ├── app_actions.dart                  # UI toast/snackbar/navigation helpers
│   │   ├── bloc_lookup.dart                  # Safe Cubit resolution helper
│   │   ├── l10n_extensions.dart              # BuildContext.l10n localization getter
│   │   ├── pid_decoder.dart                  # SAE J1979 Mode 01 & Mode 03 decoders + ESP32 JSON helpers
│   │   └── result.dart                       # Dart 3 sealed Result<S, F> (Success / FailureResult)
│   └── widgets/
│       └── curved_page_header.dart           # Shared dark-blue curved header component
└── features/
    ├── auth/                                 # SupabaseAuthRemoteDataSource, AuthRepositoryImpl, AuthCubit, SignIn/Up/OTP pages
    ├── diagnostics/
    │   ├── domain/
    │   │   ├── entities/                     # AiAnalyzeResponse, ConnectionStatus, DiagnosticReport, DtcFault, MeasuredEvidence, RankedCause, TelemetrySnapshot
    │   │   ├── repositories/                 # IObdRepository, IAiDiagnosticGateway
    │   │   ├── services/                     # RuleEngine (deterministic safety thresholds)
    │   │   └── usecases/                     # RunDiagnosticScanUseCase
    │   ├── data/
    │   │   ├── datasources/                  # AiDiagnosticDataSource, MockObdDataSource (+ BleObdDataSource FFE0)
    │   │   ├── models/                       # DtcFaultModel, MeasuredEvidenceModel, TelemetrySnapshotModel
    │   │   └── repositories/                 # ObdRepositoryImpl
    │   └── presentation/
    │       ├── bloc/                         # DashboardCubit, DashboardState
    │       ├── pages/                        # DiagnosisPage, LiveDataPage, CockpitHudPage, ReportSummaryPage, ReportCausesPage
    │       └── widgets/                      # DiagnosisStepPrecheck, DiagnosisStepScanning, DiagnosisStepCompleted, ...
    ├── history/                              # ActivityHistoryPage, HistoryCubit, ActivityLogEntity
    ├── home/                                 # HomePage, CockpitClusterView, SystemHealthCard, LiveTelemetrySection, ActiveWorkshopCard, CurvedBottomNavBar
    ├── onboarding/                           # OnboardingPage + card/expand painter widgets
    ├── profile/                              # ProfilePage, EditProfilePage, MyDevicePage, NotificationsPage, HelpSupportPage, PrivacyDataPage, LanguageUnitsPage
    ├── settings/                             # SettingsCubit, SettingsState (Arabic/English locale, units)
    ├── splash/                               # SplashPage + animated bloom wave/panels widgets
    ├── vehicle/                              # MyVehiclePage, AddVehiclePage, EditVehiclePage, VehicleCubit
    └── workshops/                            # ServiceCentersPage, CenterDetailsPage, BookAppointmentPage, BookingConfirmPage, WorkshopsCubit
```

---

## 3. Core Engineering Contracts

### Error Handling (`Result<S, F>`)
All repository and use-case operations return `Future<Result<S, Failure>>` using Dart 3 sealed classes (`Success<S, F>` and `FailureResult<S, F>`) defined in `lib/core/utils/result.dart` instead of `dartz` or uncaught exceptions.

### Hybrid AI + Offline Epistemic Boundary
1. **Online Path:** `RunDiagnosticScanUseCase` collects scanned `DtcFault` codes + `MeasuredEvidence` telemetry (`coolantTempC`, `batteryVoltageV`, `rpm`, `ltftPercent`, `stftPercent`, etc.), evaluates `RuleEngine` deterministic alerts, and calls `IAiDiagnosticGateway.analyze(...)` (`POST /api/analyze`).
2. **Offline / Unreachable AI Path:** When `IAiDiagnosticGateway` fails or network is unavailable, `RunDiagnosticScanUseCase` MUST NOT invent root causes (e.g., hardcoded ignition coil guesses) or mark the report as AI-inferred. It returns scanned DTCs + deterministic `RuleEngine` alerts + explicit offline retry status (`isAiAvailable = false`), and the UI hides `AiInferenceBadge` while prompting the user to retry when online.
