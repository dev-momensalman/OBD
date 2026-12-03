# 📋 AUDIT_CROSSCHECK_DEC2026.md — Cross-Check & Architectural Hardening Log

> **Audit Reference:** Static Code Audit (`OBD-main.zip`, Dec 3, 2026)  
> **Verification Date:** Dec 3, 2026  
> **Scope:** Cross-checked all reported Critical, High, Architecture, Security/CI, and Documentation findings directly against `main`, then implemented P0–P4 engineering hardening.

---

## 1. Cross-Check Verdict Against Prior State

Every Critical & High technical finding in the audit report was verified directly against the repository source before remediation:

| Finding | Severity | Pre-Fix Status in Repo | Remediation Applied |
| :--- | :--- | :--- | :--- |
| BLE command timeout returns `ok: true` (`ble_obd_datasource.dart:436`) | CRITICAL | Confirmed | `BleCommandCoordinator` throws typed `BleCommandTimeoutException` -> mapped to `ObdTimeoutFailure` |
| Synthetic sensor defaults (`0/90/13.8/20`) & non-null `TelemetrySnapshot` | CRITICAL | Confirmed | `TelemetrySnapshot` & `TelemetrySnapshotModel` converted to nullable fields (`double?`) + `TelemetrySource`; `tryParseTelemetryJson` leaves missing PIDs `null`; UI renders `--` |
| No evidence produces `Healthy / 98` (`run_diagnostic_scan_usecase.dart`) | CRITICAL | Confirmed | Added `RuleEngine.hasSufficientEvidence` gate -> emits `DtcSeverity.unknown` + `vehicleHealthScore: null` + `hasSufficientEvidence: false` |
| AI 6x identical sample duplication (`ai_diagnostic_datasource.dart:131`) | CRITICAL | Confirmed | `DashboardCubit` maintains genuine rolling window (`_recentSamples`); `buildAnalyzePayload` sends real timestamped samples with computed `sample_interval` (or 1 genuine evidence sample) |
| Release build signed with debug keys (`build.gradle.kts:37`) | CRITICAL | Confirmed | Added `release` `signingConfig` reading `android/key.properties` / CI env secrets + `CI_REQUIRE_RELEASE_SIGNING` tag-release guard (`android/key.properties.example`) |
| BLE discovery accepts any named device (`name.isNotEmpty`) | HIGH | Confirmed | Restricted scan to `0000FFE0` UUID or known OBD/ESP32/ELM adapter prefixes; added `isVerifiedObdAdapter` flag + post-connect `FFE1`+`FFE3/FFE2` check |
| Concurrent BLE commands share one `Completer` | HIGH | Confirmed | Serialized FIFO queue in `BleCommandCoordinator` with monotonic `req_id` and strict `cmd` matching (rejects missing/mismatched `cmd`) |
| Stale telemetry reused indefinitely | HIGH | Confirmed | Added `_connectionGeneration` token + `maxTelemetryAge` (`5s`) + cache invalidation on disconnect/mode toggle + staleness guard in `_mergeLiveTelemetry` |
| Hardcoded Health (`45/76/98`), Confidence (`0.89/0.99`), Cost (`$85–$165`) | HIGH | Confirmed | Replaced with nullable `vehicleHealthScore`, `confidenceScore`, `minCostUsd`, `maxCostUsd` and transparent `RuleEngine.computeEvidenceBasedHealthScore` |
| Hardcoded fallback vehicle (`Toyota Corolla 2018` / `1.6L`) | HIGH | Confirmed | `_buildActiveVehicleContext()` returns `null` when unset; AI payload omits unknown `vehicle` & `displacement_liters` |
| No SQL migrations / RLS tests in repo | HIGH | Confirmed | Added `supabase/migrations/0001_initial_schema_and_rls.sql` & `supabase/tests/rls_isolation_test.sql` *(requires execution against live/staging Supabase)* |
| Placeholder `applicationId` (`your_flutter_app`) | HIGH | Confirmed | Migrated Android `namespace`, `applicationId`, and Kotlin `MainActivity` to `com.obd.vision` |
| Parser overflow discards valid complete frames & splits UTF-8 | HIGH | Confirmed | Upgraded `Esp32BleFrameParser` to byte-level framing preserving multi-byte UTF-8 chunks and decoding all complete `\n` frames before tail truncation |
| Disconnect doesn't complete pending commands; unawaited `dispose` | HIGH | Confirmed | Added `abortPending(BleDisconnectedException)`, disconnect listener cleanup, and `Future<void> dispose()` awaiting teardown |
| Simplistic DTC severity (`P0217` only critical) | HIGH | Confirmed | Expanded `_knownDtcSeverityCatalog` with documented critical/warning/info codes + `DtcSeverity.unknown` fallback for unrecognized codes |
| Unsafe non-null casts in `MeasuredEvidenceModel.fromJson` | HIGH | Confirmed | Added safe `_toDoubleOrNull` & guarded list/date parsing in `MeasuredEvidenceModel` & `TelemetrySnapshotModel` |
| Missing PR CI gates (`release.yml` had no analyze/test) | HIGH | Confirmed | Added `.github/workflows/ci.yml` (format, analyze, coverage tests on PR/push) and gated `release.yml` behind `verify` job |
| Cubits importing `data/models/` (`HistoryCubit`, `ProfileCubit`) | P2 Arch | Confirmed | Moved local caching to `HistoryRepositoryImpl` / `ProfileRepositoryImpl` behind `IHistoryRepository` / `IProfileRepository` |
| ESP32 firmware & hardware-in-loop testing | External | Still Out-of-Repo | ESP32 firmware source still lives externally; real hardware/vehicle road validation remains required before production sign-off |

---

## 2. Classification of Claims

- **Implemented & Automated-Tested:** BLE command serialization/timeouts/disconnect aborts, byte-level UTF-8 parser framing, nullable sensor entities/models, evidence completeness gate, non-synthetic AI payloads, Cubit/Repository Clean Architecture decoupling.
- **Implemented (Static/Config):** Android `com.obd.vision` release signing hooks, GitHub Actions CI & gated Release workflows, Supabase DDL/RLS migration & isolation test script.
- **Requires External Environment Execution:** Running `supabase/tests/rls_isolation_test.sql` against live Supabase with two real accounts; testing `BleObdDataSource` against physical ESP32-S3/C3 firmware on a real vehicle.
