# 🔗 TRACEABILITY_MATRIX.md — Requirements Traceability Matrix (RTM)

> **Status Legend:**  
> `Implemented` (Code present) • `Unit Tested` (Dart unit tests pass) • `Integration Tested` (Widget/E2E flow tested) • `Backend Integrated` (`Synced` vs `Partial/Local`) • `Hardware Verified` (`Pending Car+ESP32 Rig`)

---

| PRD Feature | Requirement | Architecture Component | Unit / Widget Tests | Backend Integration | Hardware Verified |
|:---:|---|---|---|:---:|:---:|
| **F-001** | BLE GATT `0000FFE0` (`10 Hz`) & Simulator Telemetry | `ObdRepositoryImpl` / `BleObdDataSource` / `MockObdDataSource` | ✅ `ble_obd_protocol_test.dart`, `obd_repository_test.dart` | N/A | ⏳ Pending ESP32 Rig |
| **F-001** | Mode 03 Stored DTCs (`read_dtcs`) & Mode 07/02 | `Esp32JsonProtocol` (`PidDecoder` ready for Mode 07/02) | ✅ `ble_obd_protocol_test.dart`, `pid_decoder_test.dart` | N/A | ⏳ Pending ESP32 Rig |
| **F-002/03** | Evidence Completeness Gate & DTC Severity/Urgency | `MeasuredEvidence`, `DtcFault` (`severity` + `urgency`) | ✅ `ble_obd_protocol_test.dart`, `run_diagnostic_scan_usecase_test.dart` | N/A | ⏳ Pending ESP32 Rig |
| **F-004** | Deterministic `RuleEngine` & Hybrid Cloud AI | `RuleEngine`, `AiDiagnosticRemoteDataSource` (`/api/analyze`) | ✅ `rule_engine_test.dart`, `ai_diagnostic_datasource_test.dart` | ✅ Vercel AI (Mocked CI) | ⏳ Pending Vehicle Test |
| **F-005** | Offline Epistemic Safety & Insufficient Evidence Gate | `RunDiagnosticScanUseCase`, `ReportSummaryPage`, `ReportCausesPage` | ✅ `run_diagnostic_scan_usecase_test.dart`, `complete_flows_test.dart` | ✅ Graceful Fallback | ⏳ Pending Vehicle Test |
| **F-006** | Live Cockpit HUD (`Light` & `Dark`) | `DashboardCubit`, `CockpitClusterView`, `LiveDataPage` | ✅ `home_page_test.dart`, `complete_flows_test.dart` | N/A | ⏳ Pending 10Hz Rig |
| **F-007** | Diagnostic History & Cloud Garage | `HistoryCubit`, `SupabaseHistoryRemoteDataSource`, `VehicleCubit` | ✅ `history_clean_architecture_test.dart`, `persistence_flows_test.dart` | ⏳ Partial (RLS SQL added; Vehicles local) | N/A |
| **F-009/10** | Workshops Directory & Local Booking Requests | `WorkshopsCubit`, `BookAppointmentPage`, `BookingConfirmPage` | ✅ `workshops_clean_architecture_test.dart` | ⏳ Local Draft (Server Booking API Pending) | N/A |
| **AUTH/PRO** | Authentication & Profile Sync | `SupabaseAuthRemoteDataSource`, `ProfileCubit` | ✅ `profile_clean_architecture_test.dart`, `supabase_sync_datasources_test.dart` | ✅ Auth Synced / Profile Partial | N/A |
