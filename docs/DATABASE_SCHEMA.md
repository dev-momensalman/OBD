# 🗄️ DATABASE_SCHEMA.md — Supabase PostgreSQL & Storage Schema

> **Database Engine:** Supabase PostgreSQL (accessed via PostgREST `/rest/v1`) & Supabase Storage  
> **Project Reference:** `euekmlrxktgywjdzclvl` (`https://euekmlrxktgywjdzclvl.supabase.co`)  
> **Security Model:** Row Level Security (RLS) scoped by `auth.uid()`

---

## 1. Entity Relationship Overview

```mermaid
erDiagram
    AUTH_USERS ||--o{ VEHICLES : owns
    AUTH_USERS ||--o{ DIAGNOSTIC_REPORTS : creates
    AUTH_USERS ||--o{ SERVICE_BOOKINGS : books
    AUTH_USERS ||--o{ SUPPORT_MESSAGES : submits
    VEHICLES ||--o{ DIAGNOSTIC_REPORTS : subject_of
    VEHICLES ||--o{ SERVICE_BOOKINGS : serviced_in
    SERVICE_CENTERS ||--o{ SERVICE_BOOKINGS : receives
```

---

## 2. Authentication & Profile (`auth.users` / `AspNetUsers`)

User registration, password reset, and JWT issuance are handled directly by **Supabase Auth** (`supabase_flutter`).
- Display profile metadata stored in `auth.users.raw_user_meta_data`:
  - `full_name` (`text`)
  - `phone` (`text`)
- Optional synchronized profile projection (`AspNetUsers` / `profiles`) when using unified `.NET` + Supabase schemas:
  - `Id` (`uuid` / `text`, PK matching `auth.uid()`)
  - `FullName` (`text`), `Email` (`text`), `PhoneNumber` (`text`), `CreatedAt` (`timestamptz`).

---

## 3. Core Tables (`public` schema)

### `Vehicles`
Stores vehicles registered in the user's garage.
- `id` (`uuid`, PK)
- `user_id` (`uuid`, FK ➔ `auth.users.id`)
- `make` (`text`, e.g., `"Toyota"`)
- `model` (`text`, e.g., `"Corolla"`)
- `year` (`int`, e.g., `2021`)
- `displacement_liters` (`numeric`)
- `mileage_km` (`int`)
- `vin` (`text`, optional 17-char VIN)
- `license_plate` (`text`, optional)
- `created_at` (`timestamptz`)

### `DiagnosticReports`
Stores completed OBD-II diagnostic scan sessions with explicit separation between measured telemetry and AI inference outputs.
- `id` (`uuid`, PK)
- `user_id` (`uuid`, FK ➔ `auth.users.id`)
- `vehicle_id` (`uuid`, FK ➔ `Vehicles.id`)
- `overall_severity` (`text`: `'normal' | 'warning' | 'critical'`)
- `dtc_codes` (`jsonb`: array of `{code, description, category, status}`)
- `measured_evidence` (`jsonb`: `{coolant_temp_c, battery_voltage_v, rpm, speed_kmh, ltft_percent, stft_percent, maf_gs, throttle_pct}`)
- `rule_findings` (`jsonb`: deterministic `RuleEngine` alerts)
- `ai_summary` (`text?`, nullable when offline)
- `ranked_causes` (`jsonb`, empty `[]` when offline)
- `is_ai_available` (`boolean`)
- `pdf_storage_path` (`text?`, path inside `'reports'` bucket)
- `scanned_at` (`timestamptz`)

### `ServiceCenters`
Verified automotive workshops displayed on map & list views (`WorkshopsCubit`).
- `id` (`uuid`, PK)
- `name_en` (`text`), `name_ar` (`text`)
- `latitude` (`double precision`), `longitude` (`double precision`)
- `address_en` (`text`), `address_ar` (`text`)
- `rating` (`numeric(2,1)`), `price_tier` (`text`: `'standard' | 'premium'`)
- `specialties` (`text[]`)

### `ServiceBookings`
Tracks repair appointments and active repair lifecycle states (`ActiveWorkshopCard` & `BookingConfirmPage`).
- `id` (`uuid`, PK)
- `user_id` (`uuid`, FK ➔ `auth.users.id`)
- `vehicle_id` (`uuid`, FK ➔ `Vehicles.id`)
- `service_center_id` (`uuid`, FK ➔ `ServiceCenters.id`)
- `diagnostic_report_id` (`uuid?`, FK ➔ `DiagnosticReports.id`)
- `scheduled_at` (`timestamptz`)
- `status` (`text`: `'scheduled' | 'in_diagnosis' | 'awaiting_approval' | 'in_repair' | 'quality_check' | 'ready_for_pickup' | 'completed'`)
- `estimated_min_cost` (`numeric`), `estimated_max_cost` (`numeric`)
- `notes` (`text?`)
- `created_at` (`timestamptz`)

### `SupportMessages` & `ContactRequests`
In-app help/support submissions (`HelpSupportPage`).
- `id` (`uuid`, PK), `user_id` (`uuid`), `subject` (`text`), `message` (`text`), `status` (`text`), `created_at` (`timestamptz`).

---

## 4. Supabase Storage Buckets

| Bucket ID | Access | Purpose |
|---|---|---|
| `reports` | Private (RLS `auth.uid()`) | Exported diagnostic PDFs (`{user_id}/{report_id}.pdf`) |

> **Deployment Note:** Ensure all listed tables have PostgreSQL Row Level Security enabled (`ENABLE ROW LEVEL SECURITY`) before exposing authenticated writes directly from mobile clients.
