# OBD Vision — Competition Prototype Brief

**Version:** `1.0.0 (Build 1)` | **Platform:** Android 8.0+ (Flutter / Dart 3.9+) | **Repository:** `github.com/dev-momensalman/OBD`

---

## 1. Overview & Problem

Conventional OBD-II scanners show raw fault codes (e.g., `P0301`, `P0171`) without explaining root causes, severity, or live sensor context. Conversely, basic AI wrappers often present probabilistic guesses as facts and fail when offline.

**OBD Vision** solves this by combining **live ECU telemetry**, **offline deterministic safety rules (`RuleEngine`)**, and **safety-bounded cloud AI inference** inside a bilingual (English / Arabic) mobile app.

---

## 2. Current Prototype Status (Working Build)

| Component | Status | Summary |
| :--- | :--- | :--- |
| **Android Build** | Ready | Verified release APK (`app-release.apk`) ready for live demo. |
| **Hardware & Sim** | Complete | Dual-mode: **ESP32 BLE** (`0000FFE0` GATT) + **16-scenario Simulator**. |
| **Hybrid AI** | Complete | Cloud root-cause analysis (`Vercel AI`) + strict offline `RuleEngine` fallback. |
| **Cloud Sync** | Complete | Supabase (`Auth`, `PostgREST`, `Storage`) for profiles, vehicles, history, and workshops. |
| **UI & UX** | Complete | English/Arabic (`RTL`/`LTR`), Light & Dark Cockpit HUD, pinned headers. |
| **Verification** | Passing | **102/102** automated tests passing; **0** `flutter analyze` issues. |

---

## 3. Key Achievements

- **Clean Architecture:** Feature-First separation across 10 modules (`Presentation -> Domain <- Data`) using `Cubit`, `get_it`, and `Result<S, Failure>`, with BLE/Simulator controls decoupled behind `IObdRepository`.
- **Resilient BLE Protocol:** Custom `Esp32BleFrameParser` for fragmented 20-byte MTU JSON streams and `PidDecoder` supporting 11+ OBD-II parameters (RPM, Speed, Coolant, Voltage, Load, STFT/LTFT, TPS, MAF, IAT, MAP, Timing).
- **Safety-First AI Guardrails:** Strict separation of measured telemetry vs. AI hypotheses; offline mode displays only measured DTCs and `RuleEngine` alerts without fabricating causes or showing `AiInferenceBadge`.
- **Judge-Ready Demo Mode:** 16 deterministic fault scenarios allow full end-to-end testing inside a competition hall without a physical car.

---

## 4. Architecture & Tech Stack

- **Flow:** `Presentation (Pages, Cockpit HUD, Cubits)` -> `Domain (Entities, UseCases, IObdRepository)` <- `Data (ESP32 BLE, 16-Scenario Simulator, Vercel AI, Supabase)`
- **Stack:** `Flutter`, `Dart 3.9+`, `flutter_bloc`, `get_it`, `flutter_blue_plus`, `dio`, `supabase_flutter`, `mocktail`, `bloc_test`.

---

## 5. Next Steps

1. Multi-vehicle field validation with physical ESP32-S3/C3 hardware.
2. Predictive maintenance alerts from historical Supabase scan trends.
3. iOS release and live workshop appointment API integration.
