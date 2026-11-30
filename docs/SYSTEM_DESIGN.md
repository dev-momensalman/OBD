# 🏗️ SYSTEM_DESIGN.md — High-Level System Architecture & Component Design

> **Document Status:** Approved • Technical Specification  
> **Source:** SRS §2.1 & System Features §3  
> **System Scope:** Mobile App + OBD-II Dongle + Cloud AI Services + Workshop Portal

---

## 1. System Context & Top-Level Architecture

The platform comprises four interconnected tiers:

```mermaid
graph TD
    subgraph CarHardware["Vehicle Physical Domain"]
        ECU["Vehicle ECUs (CAN Bus / ISO 15765-4)"]
        DLC["Standard 16-Pin DLC Connector"]
        DONGLE["Wireless OBD-II Dongle (ESP32 / ELM327)"]
        ECU <--> DLC
        DLC <--> DONGLE
    end

    subgraph MobileDomain["Mobile App Domain (Flutter Client)"]
        BT_CORE["Bluetooth Manager (BLE GATT / SPP)"]
        SIM_CORE["Simulated Telemetry Generator"]
        APP_STATE["Application Core (BLoC / Clean Architecture)"]
        LOCAL_CACHE["Local Storage (Secure Storage / SharedPreferences)"]
        
        DONGLE <-->|Bluetooth 4.2+ / BLE| BT_CORE
        BT_CORE --> APP_STATE
        SIM_CORE -.->|Simulated Mode| APP_STATE
        APP_STATE <--> LOCAL_CACHE
    end

    subgraph CloudDomain["Cloud & Backend Domain (Supabase & Vercel AI)"]
        AUTH["Supabase Authentication"]
        POSTGRES["Supabase PostgreSQL (PostgREST + RLS)"]
        STORAGE["Supabase Storage ('reports' bucket)"]
        AI_MICROSERVICE["Hybrid AI Diagnostic Engine (Vercel: obd-ai-engine.vercel.app)"]
        VECTOR_DB["Automotive Vector Knowledge Store (RAG)"]
        LLM["LLM / Scenario Engine (Health, Scenarios, Analyze)"]

        APP_STATE <--> AUTH
        APP_STATE <--> POSTGRES
        APP_STATE <--> STORAGE
        APP_STATE <--> AI_MICROSERVICE
        AI_MICROSERVICE <--> VECTOR_DB
        AI_MICROSERVICE <--> LLM
    end

    subgraph WorkshopDomain["Service Center Integration (PostgREST / Portal)"]
        PORTAL["Workshop Management View / Portal"]
        POSTGRES <--> PORTAL
    end
```

---

## 2. Component Specifications

### 2.1 Hardware Interface Layer (Dongle & Protocol)
- **Microcontroller:** ESP32-WROOM-32 with integrated CAN transceiver (SN65HVD230) forwarding standardized OBD-II data as newline-delimited JSON payloads.
- **Physical Bus:** CAN 2.0B at 500 kbps (ISO 15765-4 11-bit & 29-bit IDs) and K-Line (ISO 9141-2 / ISO 14230-4).
- **Wireless Link:** Bluetooth Low Energy (BLE) GATT Service `0000FFE0` (`FFE1` TX Notify, `FFE2` RX Write, `FFE3` CMD Write+Notify).

### 2.2 Mobile Client Tier (Flutter)
- **Framework:** Flutter 3.35+ with Dart 3.9+.
- **Architectural Style:** Feature-First Clean Architecture (`lib/core` + `lib/features/*`).
- **State Management:** `Cubit` (`flutter_bloc`) for unidirectional, predictable data flows using `Result<S, F>`.
- **Offline Capability:** Scanned DTCs and deterministic `RuleEngine` findings operate fully offline with explicit AI-offline notices (no fabricated causes); vehicles and preferences persist via `SharedPreferences` and sync with Supabase when online.

### 2.3 Cloud Persistence & Authentication (Supabase Direct)
- **Authentication:** Supabase Auth (`supabase_flutter`) with Email/Password, OTP recovery, and `updateUser` profile metadata sync (`full_name`, `phone`).
- **Supabase PostgreSQL (PostgREST):** Row-Level-Secured tables (`Vehicles`, `DiagnosticReports`, `ServiceCenters`, `ServiceBookings`, `SupportMessages`, `ContactRequests`).
- **Supabase Storage:** `'reports'` bucket for diagnostic PDF exports.

### 2.4 Hybrid AI Diagnostic Microservice (Vercel)
- **Tier 1: Deterministic Rule Engine:** On-device hard checks on sensor thresholds (`RuleEngine`: Coolant >= 115°C critical / >= 105°C warning, Voltage < 11.8V under running RPM, |LTFT| > 20%).
- **Tier 2–4: Cloud Engine (`obd-ai-engine.vercel.app`):** Exposes `GET /api/health`, `GET /api/scenarios` (16 scenarios), and `POST /api/analyze` combining ML scoring, RAG grounding, and localized AR/EN LLM synthesis.

---

## 3. Communication Protocols & Latency Budgets

| Link | Protocol | Target Latency | Throughput |
|---|---|---|---|
| **Dongle ➔ Mobile** | BLE GATT (`0000FFE0` / `FFE1`, `FFE3` JSON) | < 100 ms | 10 - 20 updates/sec |
| **Mobile ➔ Supabase** | HTTPS / PostgREST (`euekmlrxktgywjdzclvl.supabase.co`) | < 300 ms | Event-driven |
| **Mobile ➔ AI Service** | REST / HTTPS (`obd-ai-engine.vercel.app/api/*`) | < 2.5 seconds | Per diagnostic session |
| **Portal ➔ Supabase** | PostgREST / Realtime Sync | < 300 ms | Push updates |
