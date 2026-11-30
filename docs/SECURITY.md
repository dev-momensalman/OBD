# 🔒 SECURITY.md — Threat Model, Privacy, & Epistemic Safety Controls

> **Framework Alignment:** STRIDE Threat Modeling • SRS §6 (Non-Functional Security & Safety)

---

## 1. STRIDE Threat Model & Mitigations

| Threat Category | Potential Threat Scenario | Mitigation Implemented |
|---|---|---|
| **Spoofing** | Unauthorized API/PostgREST access or spoofed user profile updates | Supabase Auth short-lived JWTs + deep-link PKCE/OTP verification (`obdvision://login-callback`, `obdvision://reset-password`); authenticated `Authorization: Bearer <jwt>` headers on API calls. |
| **Tampering** | Malicious tampering with OBD-II scan packets or corrupted BLE JSON frames | Strict schema/type validation in `PidDecoder` and ESP32 JSON parser (`0000FFE0`); read-only OBD-II queries (`connect`, `read_dtcs`, `live_start`, `diagnose` — no ECU actuation/flashing). |
| **Repudiation** | Disputed diagnostic verdicts when offline vs online | Immutable scan timestamps (`DateTime`), explicit `isAiAvailable` flag, deterministic `RuleEngine` attribution, and Supabase audit logs. |
| **Information Disclosure** | Leakage of VIN, GPS coordinates, or user tokens | Secrets injected via `AppEnv` (`--dart-define` / `.env`, excluded from git); Supabase PostgREST RLS (`auth.uid() = user_id`); HTTPS/TLS 1.3 transport. |
| **Denial of Service** | High-frequency telemetry streams (10–20 Hz) freezing UI or overflowing BLE buffers | Bounded stream emission + newline-framed BLE JSON buffer limits; explicit `Dio` connect/receive timeouts (`AiEngineClient`) with instant `RuleEngine`-only offline fallback. |
| **Elevation of Privilege** | One vehicle owner accessing another user's garage, reports, or bookings | Supabase PostgreSQL Row Level Security (RLS) policies enforcing `auth.uid() = user_id` on `Vehicles`, `DiagnosticReports`, `ServiceBookings`, `SupportMessages`, and `'reports'` Storage objects. |

---

## 2. Supabase Row Level Security (RLS) Baseline Policy

```sql
-- Standard user-owned table policy pattern for Vehicles, DiagnosticReports, ServiceBookings
ALTER TABLE "Vehicles" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users manage own vehicles"
ON "Vehicles"
FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- Public read-only catalog for ServiceCenters
ALTER TABLE "ServiceCenters" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated and anon read service centers"
ON "ServiceCenters"
FOR SELECT
USING (true);
```

---

## 3. AI & Diagnostic Epistemic Safety Guardrails

1. **Online Separation:** `DiagnosticReport` strictly separates `measuredEvidence` / `ruleFindings` from `rankedCauses` (`AiInferenceBadge` shown only when cloud AI produced hypotheses).
2. **Offline Guardrail:** When the network or `obd-ai-engine.vercel.app` is unreachable, the app NEVER invents placeholder Cylinder/Ignition causes and NEVER displays `AiInferenceBadge`. It shows verified DTC codes, deterministic `RuleEngine` findings, and a localized retry notice.
3. **Read-Only ECU Boundary:** Clear-DTC (`clear_dtcs` / Mode `04`) requires explicit user confirmation; no ECU calibration/flashing is permitted.
