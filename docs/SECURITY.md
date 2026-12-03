# 🔒 SECURITY.md — Threat Model, Privacy, & Epistemic Safety Controls

> **Framework Alignment:** STRIDE Threat Modeling • SRS §6 (Non-Functional Security & Safety)

---

## 1. STRIDE Threat Model & Mitigations

| Threat Category | Potential Threat Scenario | Mitigation Implemented |
|---|---|---|
| **Spoofing** | Unauthorized API/PostgREST access or spoofed user profile updates | Supabase Auth short-lived JWTs + deep-link PKCE/OTP verification (`obdvision://login-callback`, `obdvision://reset-password`); authenticated `Authorization: Bearer <jwt>` headers on API calls. |
| **Tampering** | Malicious tampering with OBD-II scan packets or corrupted BLE JSON frames | Strict byte-level framing (`Esp32BleFrameParser`), schema/type validation, explicit `BleCommandCoordinator` `cmd`/`req_id` matching, and non-actuating OBD-II query defaults (`connect`, `read_dtcs`, `live_start`, `status`). |
| **Repudiation** | Disputed diagnostic verdicts when offline vs online | Immutable scan timestamps (`DateTime`), explicit `isAiAvailable` and `hasSufficientEvidence` flags, deterministic `RuleEngine` attribution. |
| **Information Disclosure** | Leakage of VIN, GPS coordinates, or user tokens | Secrets injected via `AppEnv` (`--dart-define`, never committed); versioned Supabase RLS migrations in `supabase/migrations/0001_initial_schema_and_rls.sql`; HTTPS/TLS transport. |
| **Denial of Service** | High-frequency telemetry streams (10–20 Hz) freezing UI or overflowing BLE buffers | Bounded stream emission, single-command FIFO serialization, newline-framed BLE buffer capping on unterminated tails; `Dio` timeouts (`AiEngineClient`) with instant `RuleEngine` fallback. |
| **Elevation of Privilege** | One vehicle owner accessing another user's garage, reports, or bookings | Versioned RLS migrations enforcing `auth.uid() = "UserId"` across `Vehicles`, `DiagnosticReports`, `ServiceBookings`, `SupportMessages`, `ContactRequests`, and `'reports'` Storage objects (with staging isolation script in `supabase/tests/rls_isolation_test.sql`). |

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
3. **State-Mutating Commands Guardrail:** While ESP32 protocol constants list `clear_dtcs`, `config_set`, and `restart`, live telemetry acquisition in the app does not issue those commands automatically; any future invocation MUST gate behind explicit user confirmation and vehicle stationary checks. No ECU calibration/flashing is permitted.
