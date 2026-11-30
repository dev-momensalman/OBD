# ✅ TASKS.md — Granular Engineering Backlog

> **Format:** Epic ➔ User Story ➔ Technical Subtasks  
> **Checklist Status:** 🔲 Not Started • ⏳ In Progress • ✅ Done

---

## Epic 1: Architectural Scaffolding & Shared Core
- [x] **TASK-101:** Initialize Flutter project (`obd_vision`) with Dart 3.9+ and Android/iOS/Web targets.
- [x] **TASK-102:** Configure `pubspec.yaml` with core dependencies (`flutter_bloc`, `get_it`, `equatable`, `google_fonts`, `supabase_flutter`, `dio`, `flutter_svg`, `audioplayers`, `shared_preferences`).
- [x] **TASK-103:** Create directory layout matching Feature-First Clean Architecture (`core` + `features/*/{domain,data,presentation}`).
- [x] **TASK-104:** Implement `AppTheme.lightTheme` (`#F8FAFC` / `#FFFFFF` / `AppColors`) and dual-skin HUD assets (`CockpitClusterView` & `CockpitHudPage`).
- [x] **TASK-105:** Implement dependency injection in `lib/injection_container.dart` using `get_it`.

---

## Epic 2: OBD-II Telemetry & Dual-Mode Connectivity
- [x] **TASK-201:** Define domain entities: `TelemetrySnapshot`, `DtcFault`, `MeasuredEvidence`, `VehicleEntity`.
- [x] **TASK-202:** Implement mathematical PID formula decoders (`PidDecoder`) covering RPM, Speed, ECT, MAP, MAF, Fuel Trims, Voltage.
- [x] **TASK-203:** Build `MockObdDataSource` capable of generating realistic driving telemetry, fluctuating waves, and `/api/scenarios` fault injection.
- [x] **TASK-204:** Build `BleObdDataSource` utilizing `flutter_blue_plus` for ESP32 GATT Service `0000FFE0` (`FFE1`/`FFE2`/`FFE3` JSON protocol).
- [x] **TASK-205:** Implement `ObdRepositoryImpl` switching seamlessly between Physical BLE and Mock Simulator.
- [x] **TASK-206:** Build `DashboardCubit` exposing `TelemetrySnapshot`, `DiagnosticReport`, and `ConnectionStatus` streams.
- [x] **TASK-207:** Build `CockpitClusterView` and `LiveDataPage` with real-time gauges and alert thresholds.

---

## Epic 3: Fault Diagnosis, Rule Engine & AI Engine
- [x] **TASK-301:** Implement DTC 2-byte bitmask decoder converting raw responses to SAE standard codes (e.g., `P0301`).
- [x] **TASK-302:** Implement Tier 1 Deterministic `RuleEngine` for safety thresholds (ECT >= 115°C / >= 105°C, Voltage < 11.8V, |LTFT| > 20%).
- [x] **TASK-303:** Implement `DiagnosticReport` entity separating `measuredEvidence` / `ruleFindings` from `rankedCauses` and tracking `isAiAvailable`.
- [x] **TASK-304:** Implement `AiEngineClient` & `AiDiagnosticDataSource` integrating `/api/health`, `/api/scenarios`, and `/api/analyze` on `obd-ai-engine.vercel.app`.
- [x] **TASK-305:** Wire `RunDiagnosticScanUseCase` + `DashboardCubit` scan lifecycle with strict offline safety (no fabricated causes when offline).
- [x] **TASK-306:** Build `ReportSummaryPage` and `ReportCausesPage` with `AiInferenceBadge` and offline retry banner.

---

## Epic 4: Service Center Recommender & Work Order Tracker
- [x] **TASK-401:** Align Supabase PostgreSQL PostgREST models (`ServiceCenters`, `DiagnosticReports`, `AspNetUsers`) and Profile Auth metadata sync with safe offline fallback.
- [x] **TASK-402:** Implement service center discovery & repair estimate display in `WorkshopsCubit`.
- [x] **TASK-403:** Build `ServiceCentersPage` rendering workshop cards & map pins with ratings, distance, and booking CTA.
- [ ] **TASK-404:** Dispatch authenticated appointment bookings (`BookAppointmentPage`) to Supabase `ServiceBookings`.
- [x] **TASK-405:** Build `ActiveWorkshopCard` reflecting work order progress steps.

---

## Epic 5: Verification, Testing & Polish
- [ ] **TASK-501:** Write unit tests for `PidDecoder` validating mathematical conversions against known hex vectors.
- [ ] **TASK-502:** Write unit tests for `RuleEngine` evaluating edge threshold triggers.
- [ ] **TASK-503:** Write BLoC tests for `DashboardCubit` and `DiagnosticsCubit`.
- [ ] **TASK-504:** Execute `flutter analyze` and resolve all warnings.
- [ ] **TASK-505:** Validate Level 1 Software Simulation acceptance scenarios per SRS §10.2.
