# 🔗 TRACEABILITY_MATRIX.md — Requirements Traceability Matrix (RTM)

> **Traceability Chain:** PRD Feature ➔ SRS Requirement ➔ Architecture Component ➔ Verification Test

---

| PRD Feature | SRS Req ID | Requirement Description | Architecture Component | Test Case | Status |
|:---:|:---:|---|---|---|:---:|
| **F-001** | `FR-DAQ-001` | Collect Mode 01 / ESP32 Live Telemetry | `ObdRepositoryImpl` / `MockObdDataSource` / `BleObdDataSource` | `test/unit/obd_repository_test.dart` | ✅ Mapped |
| **F-001** | `FR-DAQ-002` | Retrieve Mode 03 Stored DTCs | `PidDecoder` / `ObdRepositoryImpl` | `test/unit/pid_decoder_test.dart` | ✅ Mapped |
| **F-001** | `FR-DAQ-004` | Capture Live Evidence Snapshot | `MeasuredEvidence` / `ObdRepositoryImpl` | `test/unit/run_diagnostic_scan_usecase_test.dart` | ✅ Mapped |
| **F-002** | `FR-DAQ-007` | Sensor Data Validation & Filtering | `PidDecoder` | `test/unit/pid_decoder_test.dart` | ✅ Mapped |
| **F-003** | `FR-DIA-001` | DTC Interpretation & System Mapping | `DtcFault` / `AiDiagnosticDataSource` | `test/unit/ai_diagnostic_datasource_test.dart` | ✅ Mapped |
| **F-004** | `FR-DIA-003` | Evaluate Deterministic Rule Engine | `RuleEngine` | `test/unit/rule_engine_test.dart` | ✅ Mapped |
| **F-004** | `FR-DIA-006` | ML Pattern Anomaly Detection | `AiDiagnosticDataSource` (`/api/analyze`) | `test/unit/ai_diagnostic_datasource_test.dart` | ✅ Mapped |
| **F-004** | `FR-AI-001` | RAG Knowledge Retrieval | `AiDiagnosticDataSource` (`retrieved`) | `test/unit/ai_diagnostic_datasource_test.dart` | ✅ Mapped |
| **F-004** | `FR-AI-004` | LLM Plain-Language Explanation & Offline Safety | `RunDiagnosticScanUseCase` | `test/unit/run_diagnostic_scan_usecase_test.dart` | ✅ Mapped |
| **F-005** | `FR-DIA-008` | Cause Ranking & Probabilities | `DiagnosticReport` / `ReportCausesPage` | `test/unit/run_diagnostic_scan_usecase_test.dart` | ✅ Mapped |
| **F-006** | `FR-MON-001` | Real-Time Telemetry Dashboard | `DashboardCubit` / `CockpitClusterView` / `CockpitHudPage` | `test/widget/home_page_test.dart` | ✅ Mapped |
| **F-007** | `FR-HIS-001` | Vehicle Diagnostic History Storage | `HistoryRemoteDataSource` (Supabase PostgREST) | `test/unit/history_clean_architecture_test.dart` | ✅ Mapped |
| **F-008** | `FR-MON-005` | Early Anomaly Warning Generation | `RuleEngine` / `LiveDataPage` | `test/unit/rule_engine_test.dart` | ✅ Mapped |
| **F-009** | `FR-APP-004` | Service Center Recommender | `WorkshopsRepositoryImpl` / `ServiceCentersPage` | `test/unit/workshops_clean_architecture_test.dart` | ✅ Mapped |
| **F-009** | `FR-APP-005` | Estimated Repair Cost Range | `WorkshopsCubit` / `CenterDetailsPage` | `test/unit/workshops_clean_architecture_test.dart` | ✅ Mapped |
| **F-010** | `FR-APP-006` | Work Order Booking & Status Tracking | `WorkshopsCubit` / `ActiveWorkshopCard` | `test/widget/complete_flows_test.dart` | ✅ Mapped |
