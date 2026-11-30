# 🔄 USER_FLOWS.md — System User Flows & Interaction Journeys

> **Scope:** Complete end-to-end user navigation & state transitions  
> **Source:** SRS §2.1.1, Use Cases UC-01 through UC-06, and Sequence Diagrams SD-01 through SD-13

---

## 1. Flow 1: Device Onboarding & Bluetooth Pairing (SD-01)

```mermaid
flowchart TD
    Start([User opens app]) --> CheckAuth{User Logged In?}
    CheckAuth -- No --> AuthScreen[Login / Sign Up Screen]
    AuthScreen --> CheckAuth
    CheckAuth -- Yes --> CheckVehicle{Vehicle Registered?}
    CheckVehicle -- No --> CreateVehicle[Register Vehicle: Make, Model, Year, VIN]
    CreateVehicle --> CheckVehicle
    CheckVehicle -- Yes --> Dashboard[Home Dashboard]

    Dashboard --> TapConnect[User taps 'Connect Scanner']
    TapConnect --> CheckBT{Bluetooth Enabled?}
    CheckBT -- No --> PromptBT[Prompt User to Enable Bluetooth]
    PromptBT --> CheckBT
    CheckBT -- Yes --> ScanBLE[Scan for BLE Peripherals]
    ScanBLE --> ListDevices[Display Discovered Devices: ESP32_OBD / ELM327]
    ListDevices --> SelectDev[User selects adapter]
    SelectDev --> Handshake[Execute ESP32 FFE0 JSON Handshake: connect, status]
    Handshake --> HandshakeOK{Handshake Successful?}
    HandshakeOK -- No --> RetryPair[Show Error: Connection Failed. Retry / Switch to Simulator]
    RetryPair --> TapConnect
    HandshakeOK -- Yes --> SaveDevice[Store Device ID & Mark Connected]
    SaveDevice --> LiveReady([Ready for Telemetry & Diagnostics])
```

---

## 2. Flow 2: Live Diagnostic Scan & AI Report Generation (SD-02, SD-03, SD-04)

```mermaid
flowchart TD
    Ready([Connected to OBD-II]) --> StartScan[User taps 'Scan Now']
    StartScan --> QueryECU[Query Mode 03 / ESP32 read_dtcs & Live Evidence]
    QueryECU --> RuleEngine[Execute Tier 1: Deterministic RuleEngine]
    RuleEngine --> CheckNet{Vercel AI Online?}

    CheckNet -- No (Offline) --> OfflineReport[Show Scanned DTCs + RuleEngine Alerts Only + Retry Banner]
    CheckNet -- Yes (Online) --> CallAnalyze[Call POST /api/analyze on obd-ai-engine.vercel.app]

    CallAnalyze --> BuildReport[Assemble Final Diagnostic Report with AiInferenceBadge]
    BuildReport --> SaveHistory[Save Report to Supabase DiagnosticReports / Local History]
    SaveHistory --> ShowReportUI[Display Report UI: Severity, Ranked Causes, Next Action, Disclaimer]
```

---

## 3. Flow 3: Service Center Discovery & Booking Lifecycle (SD-05, SD-06, SD-07, SD-08)

```mermaid
flowchart TD
    ReportView([User Views Diagnostic Report]) --> TapFindHelp[User taps 'Find Certified Workshops']
    TapFindHelp --> GetLocation[Retrieve Current GPS Location]
    GetLocation --> QueryCenters[Query Supabase ServiceCenters matching Region]
    QueryCenters --> DisplayMap[Show Interactive Map & Workshop Cards with Price Ranges]
    
    DisplayMap --> SelectCenter[User selects Workshop]
    SelectCenter --> ChooseSlot[Select Preferred Date & Timeslot]
    ChooseSlot --> ReviewQuote[Review Cost Estimate: Parts + Labor Breakdown]
    ReviewQuote --> ConfirmBooking[User taps 'Confirm Appointment']

    ConfirmBooking --> CreateWorkOrder[Create ServiceBooking in Supabase: Status = 'SCHEDULED']
    CreateWorkOrder --> NotifyCenter[Push Notification sent to Service Center Portal]
    NotifyCenter --> CustomerTrack[Customer opens 'Repair Tracker' Screen]

    subgraph WorkshopLifecycle["Workshop Repair Lifecycle"]
        CustomerTrack --> StatusScheduled[Status: SCHEDULED]
        StatusScheduled --> CarDropped[Customer Drops Car at Center]
        CarDropped --> StatusDiagnosing[Status: IN_DIAGNOSIS (Technician Verifies)]
        StatusDiagnosing --> StatusRepairing[Status: IN_REPAIR]
        StatusRepairing --> StatusQC[Status: QUALITY_CHECK & CLEAR_DTC]
        StatusQC --> StatusReady[Status: READY_FOR_PICKUP]
    end

    StatusReady --> PushReady[Send Push Notification to Owner: 'Your car is ready!']
    PushReady --> PickupCar[Owner Picks Up Vehicle & Approves Invoice]
    PickupCar --> UpdateCarHistory[Update Vehicle Historical Maintenance Ledger: Status = 'COMPLETED']
```
