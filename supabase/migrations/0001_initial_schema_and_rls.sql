-- OBD Vision — Versioned Initial Schema & Row-Level Security (RLS) Migration
-- Target: Supabase PostgreSQL (`public` & `storage` schemas)
-- Note: PascalCase column identifiers match PostgREST queries in Flutter DataSources.

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. User Profile Projection Table
CREATE TABLE IF NOT EXISTS public."AspNetUsers" (
  "Id" uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  "FullName" text,
  "Email" text,
  "PhoneNumber" text,
  "CreatedAt" timestamptz NOT NULL DEFAULT now()
);

-- 2. User Vehicles Garage
CREATE TABLE IF NOT EXISTS public."Vehicles" (
  "Id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  "UserId" uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  "Make" text NOT NULL,
  "Model" text NOT NULL,
  "Year" integer NOT NULL CHECK ("Year" >= 1980 AND "Year" <= 2100),
  "DisplacementLiters" numeric(4,2),
  "MileageKm" integer DEFAULT 0 CHECK ("MileageKm" >= 0),
  "Vin" text,
  "LicensePlate" text,
  "CreatedAt" timestamptz NOT NULL DEFAULT now()
);

-- 3. Diagnostic Scan Reports
CREATE TABLE IF NOT EXISTS public."DiagnosticReports" (
  "Id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  "UserId" uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  "VehicleId" uuid REFERENCES public."Vehicles"("Id") ON DELETE SET NULL,
  "Title" text NOT NULL,
  "Summary" text,
  "HealthScore" integer CHECK ("HealthScore" IS NULL OR ("HealthScore" >= 0 AND "HealthScore" <= 100)),
  "OverallSeverity" text NOT NULL CHECK ("OverallSeverity" IN ('Healthy', 'Normal', 'Info', 'Warning', 'Critical', 'Unknown')),
  "DtcCodes" jsonb NOT NULL DEFAULT '[]'::jsonb,
  "MeasuredEvidence" jsonb NOT NULL DEFAULT '{}'::jsonb,
  "RuleFindings" jsonb NOT NULL DEFAULT '[]'::jsonb,
  "AiSummary" text,
  "RankedCauses" jsonb NOT NULL DEFAULT '[]'::jsonb,
  "IsAiAvailable" boolean NOT NULL DEFAULT false,
  "HasSufficientEvidence" boolean NOT NULL DEFAULT true,
  "PdfStoragePath" text,
  "CreatedAt" timestamptz NOT NULL DEFAULT now()
);

-- 4. Verified Service Centers Catalog (Public Read-Only)
CREATE TABLE IF NOT EXISTS public."ServiceCenters" (
  "Id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  "Name" text NOT NULL,
  "Distance" text,
  "Rating" numeric(2,1) DEFAULT 0.0,
  "ReviewsCount" integer DEFAULT 0,
  "WorkingHours" text,
  "IsOpen" boolean NOT NULL DEFAULT true,
  "Tags" text[] NOT NULL DEFAULT '{}',
  "Address" text,
  "PhoneNumber" text,
  "Latitude" double precision,
  "Longitude" double precision,
  "CreatedAt" timestamptz NOT NULL DEFAULT now()
);

-- 5. Service Center Bookings & Repair Lifecycle
CREATE TABLE IF NOT EXISTS public."ServiceBookings" (
  "Id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  "UserId" uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  "VehicleId" uuid REFERENCES public."Vehicles"("Id") ON DELETE SET NULL,
  "ServiceCenterId" uuid NOT NULL REFERENCES public."ServiceCenters"("Id") ON DELETE RESTRICT,
  "DiagnosticReportId" uuid REFERENCES public."DiagnosticReports"("Id") ON DELETE SET NULL,
  "ScheduledAt" timestamptz NOT NULL,
  "Status" text NOT NULL DEFAULT 'scheduled' CHECK (
    "Status" IN ('scheduled', 'in_diagnosis', 'awaiting_approval', 'in_repair', 'quality_check', 'ready_for_pickup', 'completed', 'cancelled')
  ),
  "EstimatedMinCost" numeric(10,2),
  "EstimatedMaxCost" numeric(10,2),
  "Notes" text,
  "CreatedAt" timestamptz NOT NULL DEFAULT now()
);

-- 6. In-App Support & Contact Requests
CREATE TABLE IF NOT EXISTS public."SupportMessages" (
  "Id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  "UserId" uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  "Subject" text NOT NULL,
  "Message" text NOT NULL,
  "Status" text NOT NULL DEFAULT 'open',
  "CreatedAt" timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."ContactRequests" (
  "Id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  "UserId" uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  "Subject" text NOT NULL,
  "Message" text NOT NULL,
  "CreatedAt" timestamptz NOT NULL DEFAULT now()
);

-- Enable Row Level Security (RLS) on ALL public tables
ALTER TABLE public."AspNetUsers" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."Vehicles" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."DiagnosticReports" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."ServiceCenters" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."ServiceBookings" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."SupportMessages" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."ContactRequests" ENABLE ROW LEVEL SECURITY;

-- Strict auth.uid() Isolation Policies
DROP POLICY IF EXISTS "users_manage_own_profile" ON public."AspNetUsers";
CREATE POLICY "users_manage_own_profile"
  ON public."AspNetUsers" FOR ALL
  USING (auth.uid() = "Id")
  WITH CHECK (auth.uid() = "Id");

DROP POLICY IF EXISTS "users_manage_own_vehicles" ON public."Vehicles";
CREATE POLICY "users_manage_own_vehicles"
  ON public."Vehicles" FOR ALL
  USING (auth.uid() = "UserId")
  WITH CHECK (auth.uid() = "UserId");

DROP POLICY IF EXISTS "users_manage_own_reports" ON public."DiagnosticReports";
CREATE POLICY "users_manage_own_reports"
  ON public."DiagnosticReports" FOR ALL
  USING (auth.uid() = "UserId")
  WITH CHECK (auth.uid() = "UserId");

DROP POLICY IF EXISTS "public_read_service_centers" ON public."ServiceCenters";
CREATE POLICY "public_read_service_centers"
  ON public."ServiceCenters" FOR SELECT
  USING (true);

DROP POLICY IF EXISTS "users_manage_own_bookings" ON public."ServiceBookings";
CREATE POLICY "users_manage_own_bookings"
  ON public."ServiceBookings" FOR ALL
  USING (auth.uid() = "UserId")
  WITH CHECK (auth.uid() = "UserId");

DROP POLICY IF EXISTS "users_manage_own_support" ON public."SupportMessages";
CREATE POLICY "users_manage_own_support"
  ON public."SupportMessages" FOR ALL
  USING (auth.uid() = "UserId")
  WITH CHECK (auth.uid() = "UserId");

DROP POLICY IF EXISTS "users_manage_own_contacts" ON public."ContactRequests";
CREATE POLICY "users_manage_own_contacts"
  ON public."ContactRequests" FOR ALL
  USING (auth.uid() = "UserId")
  WITH CHECK (auth.uid() = "UserId");

-- Private Storage Bucket ('reports') scoped to "{user_id}/..."
INSERT INTO storage.buckets (id, name, public)
VALUES ('reports', 'reports', false)
ON CONFLICT (id) DO UPDATE SET public = false;

DROP POLICY IF EXISTS "users_access_own_report_files" ON storage.objects;
CREATE POLICY "users_access_own_report_files"
  ON storage.objects FOR ALL
  USING (
    bucket_id = 'reports'
    AND (storage.foldername(name))[1] = auth.uid()::text
  )
  WITH CHECK (
    bucket_id = 'reports'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );
