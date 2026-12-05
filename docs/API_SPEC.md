# 🔌 API_SPEC.md — Hardware BLE (ESP32 FFE0), Vercel AI Engine & Supabase API

> **Protocol Contracts:** ESP32 BLE Custom JSON (`0000FFE0`) • Hybrid AI REST API (Vercel) • Supabase Direct (`Auth` / `PostgREST` / `Storage`)

---

## 1. ESP32 OBD-II Hardware BLE GATT Contract (`0000FFE0`)

Unlike legacy raw AT-over-FFF0 firmwares, the ESP32 OBD-II adapter exposes a Nordic/HM-10-compatible BLE GATT profile carrying **newline-delimited JSON (`\n`)** messages:

| GATT Element | UUID | Properties | Purpose |
|---|---|---|---|
| **OBD Service** | `0000FFE0-0000-1000-8000-00805F9B34FB` | Primary Service | Main ESP32 OBD-II communication service |
| **TX Characteristic** | `0000FFE1-0000-1000-8000-00805F9B34FB` | `Notify` | High-frequency live telemetry packets (`live_data`) |
| **RX Characteristic** | `0000FFE2-0000-1000-8000-00805F9B34FB` | `Write` | Inbound write channel |
| **CMD Characteristic** | `0000FFE3-0000-1000-8000-00805F9B34FB` | `Write` + `Notify` | Command requests & structured JSON responses |

### Supported Commands (`FFE3` Write ➔ `FFE3` Notify)
`connect` • `disconnect` • `status` • `read_dtcs` • `clear_dtcs` • `live_start` • `live_stop` • `diagnose` • `config_get` • `config_set` • `restart`

```json
// Request Example (FFE3 Write, terminated by '\n') — mandatory req_id + 10Hz interval (100ms)
{"cmd":"live_start","req_id":1,"interval_ms":100}

// Live Telemetry Push (FFE1 Notify, terminated by '\n')
{
  "type": "live_data",
  "rpm": 2150,
  "speed": 65,
  "coolant_temp": 92.0,
  "battery_v": 14.1,
  "engine_load": 41.0,
  "throttle": 24.0,
  "maf": 14.2,
  "stft_b1": 1.8,
  "ltft_b1": 2.4
}

// DTC Read Response (FFE3 Notify — requires matching cmd, req_id, and ok:true)
{"cmd":"read_dtcs","req_id":2,"ok":true,"dtcs":[{"code":"P0301","status":"stored","description":"Cylinder 1 Misfire Detected"}]}
```

> **Simulator Scenarios Mapping:** When running without physical hardware, `MockObdDataSource` models these same `telemetry` & `dtcs` payloads and aligns presets with `/api/scenarios`.

---

## 2. Cloud Hybrid AI Diagnostic Engine (Vercel)

**Base URL:** `https://obd-ai-engine.vercel.app` (configured via `AppEnv.aiEngineBaseUrl`)  
**Client:** `lib/core/network/ai_engine_client.dart` (`Dio` JSON client with optional `Authorization: Bearer <supabase_jwt>`)

### Available Endpoints (Contract Specification — Hardware/Staging Verification Tracked Separately)

| Method | Path | Purpose | App Consumer | Verification State |
|---|---|---|---|---|
| `GET` | `/api/health` | Engine liveness & active `llm_provider` (`{"ok":true,"llm_provider":...}`) | `AiEngineClient` / `AiDiagnosticDataSource` | Implemented & Mock-Tested |
| `GET` | `/api/scenarios` | 16 built-in test & diagnostic fault scenarios (AR/EN titles, DTCs, sample values) | `AiDiagnosticDataSource` / `MockObdDataSource` / Simulation UI | Implemented & Mock-Tested |
| `POST` | `/api/analyze` | 4-Tier Hybrid AI synthesis (`RuleEngine` + ML Anomaly + RAG + LLM explanation) | `AiDiagnosticDataSource` | Implemented & Mock-Tested |
| `POST` | `/api/diagnose` | Full hardware/session diagnostic summary endpoint | Optional server diagnostics | Planned / Backend Contract |
| `POST` | `/api/connect` / `/api/disconnect` / `/api/status` | Server-side session & virtual dongle status endpoints | Diagnostic backend tooling | Planned / Backend Contract |
| `GET` | `/api/live` / `/api/dtcs` / `/api/clear_dtcs` | Server-side simulator endpoints | Backend/Postman harness | Planned / Backend Contract |

### `POST /api/analyze` Payload & Response

**Request Payload:**
```json
{
  "vehicle": {
    "make": "Toyota",
    "model": "Corolla",
    "year": 2021,
    "mileage": 64200
  },
  "dtcs": ["P0301", "P0171"],
  "samples": [
    {
      "rpm": 2150,
      "speed": 65,
      "coolant_temp": 94.0,
      "battery_v": 14.1,
      "engine_load": 42.0,
      "throttle": 23.0,
      "maf": 12.8,
      "stft_b1": 4.2,
      "ltft_b1": 8.5,
      "iat": 34.0,
      "map_kpa": 48.0,
      "timing_adv": 14.5
    }
  ],
  "sample_interval": 0.25,
  "displacement_liters": 1.8,
  "lang": "ar"
}
```

**Response Contract:**
Parsed by `AiDiagnosticDataSource` into `AiAnalyzeResponse` (`summary`, `rankedCauses` with calibrated probabilities, `nextSteps`, `ruleFindings`, `retrieved`, `evidenceIds`, `ml`, `severityOverride`).

---

## 3. Supabase Direct API (`Auth`, `PostgREST`, `Storage`)

**Project Base URL:** `https://euekmlrxktgywjdzclvl.supabase.co` (`AppEnv.supabaseUrl`)

| Service | Usage in App | Notes |
|---|---|---|
| **Supabase Auth (`/auth/v1`)** | `signInWithPassword`, `signUp`, OTP / recovery emails, `updateUser` (`full_name`, `phone`), `signOut` | Deep links: `obdvision://login-callback`, `obdvision://reset-password`. Email provider enabled; Google OAuth disabled unless enabled in dashboard. |
| **PostgREST (`/rest/v1`)** | Authenticated CRUD queries secured by Row Level Security (RLS) using the logged-in user's JWT | Tables documented in `docs/DATABASE_SCHEMA.md` (`Vehicles`, `ServiceBookings`, `DiagnosticReports`, `SupportMessages`, `ContactRequests`, `ServiceCenters`). |
| **Supabase Storage (`/storage/v1`)** | `'reports'` bucket for PDF diagnostic exports & attachment uploads | Authenticated per-user folder policies. |

> **Offline Fail-Safe Rule:** If Vercel AI (`POST /api/analyze`) or network connectivity fails during a scan, the app records `isAiAvailable = false`, displays scanned DTCs + deterministic `RuleEngine` findings only, suppresses fabricated cause lists / `AiInferenceBadge`, and renders an explicit offline retry banner.
