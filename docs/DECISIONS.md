# 💡 DECISIONS.md — Architecture Decision Records (ADR)

> **Format:** Context, Decision, Consequences, Status

---

## ADR-001: Mobile Framework Selection (Flutter)
- **Status:** Accepted
- **Context:** Need cross-platform support (Android, iOS) with high-performance 60 FPS custom rendering for automotive HUD gauges and dials.
- **Decision:** Adopt Flutter 3.35+ with Dart.
- **Consequences:** Single shared codebase, rich Canvas/CustomPainter capabilities for speedometer/tachometer gauges, strong ecosystem for Bluetooth and Firebase.

---

## ADR-002: State Management (BLoC / Cubit)
- **Status:** Accepted
- **Context:** Complex asynchronous telemetry streams, hardware connection states, and diagnostic flows require predictable, testable state management.
- **Decision:** Adopt `flutter_bloc` with Cubit for straightforward state management and Bloc for event-driven telemetry.
- **Consequences:** Clear unidirectional data flow, separation of business logic from UI, first-class testability with `bloc_test`.

---

## ADR-003: Hybrid 4-Tier AI Diagnostic Architecture
- **Status:** Accepted
- **Context:** Relying solely on an LLM causes dangerous hallucinations; relying solely on rule engines fails to explain complex multi-system interactions in plain language.
- **Decision:** Combine:
  1. Deterministic Rule Engine for critical safety bounds.
  2. Machine Learning for pattern anomaly detection.
  3. RAG over indexed OEM repair manuals to ground knowledge.
  4. LLM strictly for structuring plain-language explanations.
- **Consequences:** Eliminates hallucinations, preserves safety guarantees, and delivers human-friendly explanations.

---

## ADR-004: Dual-Mode OBD-II Pipeline (Simulated & Physical BLE)
- **Status:** Superseded in part by **ADR-005** (retains Simulated fallback via `MockObdDataSource`; physical transport updated to ESP32 Custom JSON over `0000FFE0`)
- **Context:** Developers and AI coding agents cannot plug into a physical car during continuous development.
- **Decision:** Implement `IObdRepository` with a toggleable `MockObdDataSource` generating synthetic telemetry and DTC fault scenarios.
- **Consequences:** Instant vibe-coding without hardware; frictionless local automated testing.

---

## ADR-005: Migration to Supabase Direct, Vercel AI Engine, Light Figma UI & ESP32 `0000FFE0` JSON
- **Status:** Accepted
- **Context:** As the codebase matured into an implementation-complete Feature-First client, Firebase packages were replaced with Supabase (`supabase_flutter`), a custom lightweight `Result<S, F>` sealed hierarchy replaced `dartz`, the production UI moved from Dark Cockpit to the Light Figma design system with dual-skin HUD support, the cloud AI engine went live on Vercel (`obd-ai-engine.vercel.app`), and the ESP32 OBD-II hardware team standardized on custom newline-delimited JSON over BLE GATT Service `0000FFE0`.
- **Decision:**
  1. **Backend & Auth:** Supersede `ADR-001` Firebase usage with **Supabase Direct** (`Auth` + `PostgREST` + `Storage` on `euekmlrxktgywjdzclvl.supabase.co`).
  2. **Functional Error Handling:** Use `lib/core/utils/result.dart` (`Result<S, F>`, `Success`, `FailureResult`) instead of `dartz`.
  3. **AI & Offline Safety:** Integrate `GET /api/health`, `GET /api/scenarios`, and `POST /api/analyze` on Vercel (`obd-ai-engine.vercel.app`). When offline, show scanned DTCs + deterministic `RuleEngine` alerts + explicit offline retry prompt without fabricated causes or AI inference badges.
  4. **BLE Hardware Protocol:** Communicate with ESP32 dongles via GATT Service `0000FFE0` (`FFE1` TX Notify, `FFE2` RX Write, `FFE3` CMD Write+Notify) using JSON commands (`connect`, `disconnect`, `status`, `read_dtcs`, `clear_dtcs`, `live_start`, `live_stop`, `diagnose`, `config_get`, `config_set`, `restart`).
  5. **UI Theme:** Adopt Light Figma Design System (`Plus Jakarta Sans` / `Cairo`, `#FFFFFF`/`#F8FAFC` surfaces) across main screens, retaining `CockpitClusterView` light skin (`#FFFFFF` card) on Home and dark night skin (`CockpitHudPage`) for fullscreen HUD.
- **Consequences:** Zero unused Firebase SDK bloat, strict epistemic safety offline, direct live compatibility with Vercel AI and ESP32 hardware firmware.
