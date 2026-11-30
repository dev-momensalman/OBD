# 📦 DEPENDENCIES.md — Pubspec Dependency Catalog & Engineering Justification

> **Policy (`RULES.md` §1.4):** Zero bloated or unvetted packages; prefer official Flutter, Supabase, and well-maintained community libraries matching `pubspec.yaml`.

---

## 1. Runtime Dependencies (`pubspec.yaml`)

| Package | Version Constraint | Role in Architecture | Justification |
|---|---|---|---|
| `flutter_bloc` | `^9.1.1` | Presentation State (`Cubit`) | Clean unidirectional state emission (`DashboardCubit`, `AuthCubit`, `ProfileCubit`, `VehicleCubit`, `HistoryCubit`, `WorkshopsCubit`, `SettingsCubit`). |
| `equatable` | `^3.0.0` | Value Equality | Immutability for domain entities, `Failure` objects, and Cubit states without codegen overhead. |
| `get_it` | `^9.3.0` | Service Locator / DI | Decoupled injection of DataSources, Repositories, UseCases, and Cubits in `lib/injection_container.dart`. |
| `google_fonts` | `^8.1.0` | Typography | Loads `Inter` (`AppTheme.lightTheme`) and HUD/numeral typography cleanly across Android/iOS. |
| `flutter_svg` | `^2.0.17` | Vector Assets | Crisp SVG icons, badges, and Figma vector artwork without raster scaling artifacts. |
| `audioplayers` | `^6.7.1` | Cockpit Audio Alerts | Plays non-intrusive acoustic alerts for critical overheating / voltage warnings. |
| `shared_preferences` | `^2.5.5` | Local Persistence | Persists onboarding completion, selected language/units, active vehicle cache, and connectivity preferences (`AppPreferences`). |
| `supabase_flutter` | `^2.18.3` | Cloud Backend | Supabase Auth (Email/OTP/session restore), PostgREST database queries, and Storage (`'reports'`). |
| `dio` | `^5.11.1` | HTTP REST Client | Drives `AiEngineClient` calls to `obd-ai-engine.vercel.app` (`/api/health`, `/api/scenarios`, `/api/analyze`) with timeouts and interceptors. |
| `flutter_blue_plus` | `^1.35.5` *(Phase 4)* | Physical BLE Transport | Low-latency BLE GATT access for ESP32 OBD-II dongles over Service `0000FFE0` (`FFE1`/`FFE2`/`FFE3`). |
| `flutter_localizations` + `intl` | SDK / `any` | Localization (AR / EN) | Full RTL Arabic and LTR English ARB codegen via `flutter gen-l10n`. |
| `cupertino_icons` | `^1.0.8` | Standard Icons | iOS-style system icons where needed. |

---

## 2. Dev & Verification Dependencies

| Package | Version Constraint | Purpose |
|---|---|---|
| `flutter_lints` | `^5.0.0` | Enforces strict Dart analysis rules (`flutter analyze` must pass with 0 issues). |
| `mocktail` | `^1.0.5` | Null-safe mocking for repository, AI gateway, and BLE tests. |
| `bloc_test` | `^10.0.1` | Deterministic Cubit state emission verification. |
| `integration_test` | SDK | End-to-end chained flow verification (`test/integration/chained_app_journey_test.dart`). |

---

## 3. Superseded / Deprecated Packages (Explicitly Avoided)
- **`dartz`:** Replaced by lightweight Dart 3 sealed `Result<S, F>` (`lib/core/utils/result.dart`).
- **`firebase_core` / `cloud_firestore` / `firebase_auth`:** Replaced by `supabase_flutter` (`ADR-005`).
- **`fl_chart`:** Custom lightweight painters (`CockpitClusterView` and segmented progress widgets) handle all gauges cleanly.
