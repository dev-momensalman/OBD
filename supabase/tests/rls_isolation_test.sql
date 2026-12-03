-- RLS Two-User Isolation Verification Script
-- Run via `supabase test db` or inside a rolled-back psql transaction against staging/local Supabase.

BEGIN;

-- Create two isolated synthetic auth users
INSERT INTO auth.users (id, email)
VALUES
  ('11111111-1111-1111-1111-111111111111', 'alice@test.local'),
  ('22222222-2222-2222-2222-222222222222', 'bob@test.local')
ON CONFLICT (id) DO NOTHING;

-- Act as Alice
SET LOCAL ROLE authenticated;
SET LOCAL "request.jwt.claims" TO '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}';

INSERT INTO public."Vehicles" ("Id", "UserId", "Make", "Model", "Year")
VALUES ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'Toyota', 'Corolla', 2020);

INSERT INTO public."DiagnosticReports" ("Id", "UserId", "VehicleId", "Title", "OverallSeverity")
VALUES ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '11111111-1111-1111-1111-111111111111', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'P0301 Misfire', 'Warning');

-- Switch to Bob and assert Alice's records are invisible (0 rows)
SET LOCAL "request.jwt.claims" TO '{"sub":"22222222-2222-2222-2222-222222222222","role":"authenticated"}';

DO $$
DECLARE
  v_count integer;
  r_count integer;
BEGIN
  SELECT count(*) INTO v_count FROM public."Vehicles";
  SELECT count(*) INTO r_count FROM public."DiagnosticReports";
  IF v_count <> 0 OR r_count <> 0 THEN
    RAISE EXCEPTION 'RLS ISOLATION VIOLATION: Bob saw % vehicles and % reports!', v_count, r_count;
  END IF;
END $$;

ROLLBACK;
