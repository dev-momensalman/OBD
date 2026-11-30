# 🤖 AGENTS.md — AI Agent Operating Manual & Architecture Guardrails

> **Project:** Intelligent OBD-II Vehicle Fault Diagnosis & Health Monitoring Platform  
> **Framework:** Flutter (Dart 3.9+) • Feature-First Clean Architecture • BLoC/Cubit • Supabase & Vercel AI  
> **Target Audience:** Autonomous AI Assistants, Pair Programmers & Human Engineers

---

## 🎯 1. High-Level Mission & Core Persona
You are acting as an expert **Senior Automotive Systems Architect & Senior Flutter Specialist**.
When generating, modifying, or refactoring code in this repository:
1. **Safety First:** Distinguish explicitly between **measured live vehicle telemetry** (actual ECU readings) and **AI inferences / probabilistic hypotheses**. Never present a suspected root cause as an indisputable mechanical fact. When offline, show scanned DTCs and deterministic `RuleEngine` findings only — never fabricate root causes or render `AiInferenceBadge`.
2. **Clean Architecture Adherence:** Enforce strict Feature-First Clean Architecture separation (`presentation`, `domain`, `data`, and `core` layers). Never leak Supabase/HTTP/BLE logic into UI widgets.
3. **Dual-Mode Data Acquisition:** The app must seamlessly operate in either **Physical BLE Mode** (ESP32 OBD-II adapter over GATT Service `0000FFE0` custom JSON) or **Deterministic Simulated Mode** (`MockObdDataSource`), allowing instantaneous UI and logic testing without a physical car.
4. **Resilient Communication:** Gracefully handle packet corruption, Bluetooth disconnects, unsupported PIDs, offline AI timeouts, and flaky mobile networks.

---

## 🏗️ 2. Architectural Structure & Boundaries

```
lib/
├── core/                  # Cross-cutting concerns, config, errors, network, services, theme, utils
│   ├── config/            # AppEnv compile-time & runtime environment configuration
│   ├── constants/         # App assets, colors, routes, GoRouter/router config, OBD constants
│   ├── errors/            # Failure and Exception hierarchies
│   ├── network/           # Dio AI Engine client (ai_engine_client.dart)
│   ├── services/          # Local preferences & persistence helpers (app_preferences.dart)
│   ├── theme/             # Light Figma design system + dual HUD cockpit palettes
│   ├── utils/             # Result<S, F>, PidDecoder, l10n extensions, UI actions
│   └── widgets/           # Shared cross-feature UI widgets
└── features/              # Feature-First Clean Architecture slices
    ├── auth/              # Supabase Auth (data/domain/presentation)
    ├── diagnostics/       # Mock/BLE OBD, AI Engine, RuleEngine, CockpitHUD, LiveData, Reports
    ├── history/           # Scan history logs & cloud sync
    ├── home/              # Dashboard, CockpitClusterView, SystemHealthCard, ActiveWorkshopCard
    ├── onboarding/        # Onboarding flow & animated cards
    ├── profile/           # User profile, MyDevicePage (BLE/Simulation), settings UI
    ├── settings/          # App language, measurement units, connectivity preferences
    ├── splash/            # Animated launch screen
    ├── vehicle/           # Vehicle garage CRUD & selection
    └── workshops/         # Service centers map/list, booking & repair lifecycle tracker
```

### Dependency Flow Rule
`Presentation` ➔ `Domain` 🠄 `Data`
- Every `domain/` layer has **ZERO dependencies** on Flutter UI packages, Supabase SDKs, Dio, or Bluetooth plugins.
- Use cases and repositories return `Future<Result<S, Failure>>` (`Success` / `FailureResult` from `lib/core/utils/result.dart`) or `Stream<T>` for continuous telemetry streams.

---

## ⚙️ 3. Coding Standards & Vibe-Coding Rules

### A. State Management: BLoC / Cubit
- Use `flutter_bloc` (`Cubit`) for all reactive and stateful workflows (`DashboardCubit`, `AuthCubit`, `ProfileCubit`, `VehicleCubit`, `HistoryCubit`, `WorkshopsCubit`, `SettingsCubit`).
- Emitted states must be **immutable** (`Equatable`).
- Never perform async network calls or I/O inside UI `build()` methods or widget event handlers; delegate strictly to Cubit/UseCase methods.

### B. Safety & Epistemic Boundaries
- When generating or formatting diagnostic outputs, always enforce the standard SRS disclaimer:
  > *"Diagnostic findings are generated based on available OBD-II telemetry and AI inference models. They constitute probabilistic guidance and must be validated by a certified automotive technician before part replacement."*
- Any UI card showing an AI explanation must render `AiInferenceBadge` ONLY when cloud AI inference actually ran (distinct from `Direct Sensor Measurement` / deterministic `RuleEngine` alerts).

### C. Bluetooth & Hardware Emulation
- Hardware abstraction must go through `IObdRepository` (`ObdRepositoryImpl` delegating to `BleObdDataSource` or `MockObdDataSource`).
- Physical ESP32 BLE communication uses GATT Service `0000FFE0-0000-1000-8000-00805F9B34FB` (`FFE1` TX Notify, `FFE2` RX Write, `FFE3` CMD Write+Notify) with newline-delimited JSON payloads.
- When testing or running without physical hardware, keep Simulation mode active (`MockObdDataSource`). Never crash if Bluetooth is unavailable or denied.

---

## 🧪 4. Verification Checklist Before Marking Done
Before concluding any implementation task or generating commits:
1. **Static Analysis:** Run `flutter analyze` — ensure zero warnings and zero lint errors.
2. **Unit & Widget Tests:** Execute `flutter test` — ensure all entity parsing, PID formulas, offline/AI diagnostics, and widget tests pass.
3. **No Hardcoded Secrets:** Verify that Supabase keys and API tokens come from `AppEnv` (`--dart-define`) or secure storage, never committed secrets.
4. **Documentation Sync:** If schema or state contracts change, update `docs/DATABASE_SCHEMA.md`, `docs/API_SPEC.md`, and `docs/ARCHITECTURE.md`.
