-- Apply once in Supabase SQL Editor for databases created before trip archive v3.
-- Safe to run more than once.

ALTER TABLE public.trips
  ADD COLUMN IF NOT EXISTS elapsed_seconds INTEGER NOT NULL DEFAULT 0;

ALTER TABLE public.track_points
  ADD COLUMN IF NOT EXISTS segment_index INTEGER NOT NULL DEFAULT 0;

ALTER TABLE public.waypoints
  ADD COLUMN IF NOT EXISTS captured_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS distance_km_at_capture DOUBLE PRECISION,
  ADD COLUMN IF NOT EXISTS elapsed_seconds_at_capture INTEGER,
  ADD COLUMN IF NOT EXISTS speed_mps_at_capture DOUBLE PRECISION;

NOTIFY pgrst, 'reload schema';
