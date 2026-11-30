# 🗺️ IMPLEMENTATION_PLAN.md — Staged Engineering Roadmap

> **Target Timeline:** Sprints 1 to 6 (Full MVP Delivery)  
> **Strategy:** Incremental, test-driven delivery with active simulated fallback for rapid vibe coding.

---

## Phase Overview

```mermaid
gantt
    title Engineering Implementation Timeline
    dateFormat  YYYY-MM-DD
    section Phase 1: Core Scaffolding
    Clean Architecture & DI setup       :2026-10-15, 5d
    Design System & Cockpit Theme       :2026-10-18, 4d
    section Phase 2: Telemetry & OBD
    Mock OBD Simulator                  :2026-10-22, 4d
    Physical BLE Manager & PID Parsers  :2026-10-25, 7d
    Live Gauges & Dashboard BLoC        :2026-10-30, 5d
    section Phase 3: AI Diagnostic Engine
    DTC Decoding & Rule Engine          :2026-11-04, 6d
    RAG Knowledge Base & Gemini LLM     :2026-11-09, 8d
    Diagnostic Report Presentation      :2026-11-15, 5d
    section Phase 4: Workshop & Booking
    Supabase Schema & Auth              :2026-11-20, 6d
    Service Center Maps & Pricing       :2026-11-25, 6d
    Work Order Lifecycle Tracker        :2026-12-01, 7d
    section Phase 5: Verification & Polish
    End-to-End Testing & Field Trials   :2026-12-08, 10d
```

---

## Detailed Sprint Milestones

### 🏁 Phase 1: Foundations, Design System & DI
- Setup `get_it` dependency injection container.
- Implement Light Figma Design System (`AppTheme.lightTheme`, `AppColors`), responsive layouts, and `Inter` typography.
- Implement core UI widgets: `CockpitClusterView`, `SystemHealthCard`, `CurvedPageHeader`, `ActiveWorkshopCard`.

### 🏁 Phase 2: Dual-Mode OBD-II Telemetry
- Implement `IObdRepository` (`ObdRepositoryImpl`) with dual data sources:
  1. `MockObdDataSource`: Generates realistic fluctuating RPM/Speed waves, scenario telemetry aligned with `/api/scenarios`, and simulated DTC triggers (`P0301`, `P0171`).
  2. `BleObdDataSource`: Connects to physical ESP32 OBD-II dongles via `flutter_blue_plus` over Service `0000FFE0` (`FFE1`/`FFE2`/`FFE3` JSON).
- Implement binary bitmask parsers and Mode 01 PID formulas (`PidDecoder`).
- Connect live stream to `DashboardCubit` and render dual-skin cluster HUD (`CockpitClusterView` & `CockpitHudPage`).

### 🏁 Phase 3: Hybrid Diagnostic Engine & Reports
- Implement Mode 03 DTC reader and measured evidence snapshot builder (`MeasuredEvidence`).
- Build Tier 1 `RuleEngine` for deterministic safety checks (overheating, low voltage, excessive fuel trim).
- Implement `AiEngineClient` + `AiDiagnosticDataSource` calling `https://obd-ai-engine.vercel.app` (`/api/health`, `/api/scenarios`, `/api/analyze`) with explicit offline RuleEngine-only safety fallback.
- Construct interactive `ReportSummaryPage` & `ReportCausesPage` with severity badges and conditional `AiInferenceBadge`.

### 🏁 Phase 4: Cloud Garage & Service Center Booking
- Integrate Supabase Auth (Email/Password, OTP recovery, `updateUser` profile metadata sync).
- Configure Supabase PostgreSQL PostgREST tables (`Vehicles`, `DiagnosticReports`, `ServiceCenters`, `ServiceBookings`, `SupportMessages`) and Storage `'reports'` bucket.
- Implement interactive map and workshop catalog (`ServiceCentersPage`) with repair cost range visibility.
- Build real-time repair tracker (`ActiveWorkshopCard`) reflecting booking lifecycle transitions.

### 🏁 Phase 5: Hardening, Verification & Audit
- Run 3-level verification per SRS §10 (Software simulation, hardware simulation, real vehicle).
- Static analysis audit: Zero `flutter analyze` lints.
- Final documentation audit against PRD and SRS requirements.
