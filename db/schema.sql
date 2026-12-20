CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS citext;
CREATE TABLE IF NOT EXISTS events (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text NOT NULL UNIQUE,
 starts_at timestamptz NOT NULL, ends_at timestamptz NOT NULL,
 campus_lat double precision, campus_lon double precision,
 geofence_radius_m integer NOT NULL DEFAULT 500,
 emergency_shutdown boolean NOT NULL DEFAULT false,
 created_at timestamptz NOT NULL DEFAULT now(),
 CHECK (ends_at > starts_at), CHECK (geofence_radius_m BETWEEN 50 AND 10000)
);
INSERT INTO events(name,starts_at,ends_at) VALUES
 ('MOODI-CONNECT Festival','2026-12-20T18:30:00Z','2026-12-24T18:30:00Z')
ON CONFLICT(name) DO NOTHING;
CREATE TABLE IF NOT EXISTS attendees (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id citext UNIQUE NOT NULL,
 password_hash text NOT NULL, display_name text NOT NULL,
 category text NOT NULL CHECK(category IN ('resident','visitor')),
 profile_active boolean NOT NULL DEFAULT false,
 created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS consent_records (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), attendee_id uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 agreement_version text NOT NULL, accepted_at timestamptz NOT NULL DEFAULT now(), accepted boolean NOT NULL CHECK(accepted)
);
CREATE TABLE IF NOT EXISTS location_verifications (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), attendee_id uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 accuracy_m double precision NOT NULL, distance_m double precision NOT NULL,
 passed boolean NOT NULL, verified_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS location_verifications_attendee_time ON location_verifications(attendee_id,verified_at DESC);
CREATE TABLE IF NOT EXISTS selfie_verifications (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 attendee_id uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 location_verification_id uuid NOT NULL REFERENCES location_verifications(id) ON DELETE CASCADE,
 storage_name text NOT NULL UNIQUE, captured_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS selfie_verifications_attendee_time ON selfie_verifications(attendee_id,captured_at DESC);
CREATE TABLE IF NOT EXISTS recovery_codes (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), attendee_id uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 code_hash text NOT NULL, used_at timestamptz, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS swipes (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), from_attendee uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 to_attendee uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 direction text NOT NULL CHECK(direction IN ('like','pass')), created_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(from_attendee,to_attendee), CHECK(from_attendee<>to_attendee)
);
CREATE TABLE IF NOT EXISTS matches (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), attendee_a uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 attendee_b uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 created_at timestamptz NOT NULL DEFAULT now(), ended_at timestamptz,
 CHECK(attendee_a<attendee_b), UNIQUE(attendee_a,attendee_b)
);
CREATE TABLE IF NOT EXISTS match_confirmations (
 match_id uuid NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
 attendee_id uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 confirmed_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(match_id,attendee_id)
);
CREATE TABLE IF NOT EXISTS match_images (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), match_id uuid NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
 sender_id uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 storage_name text NOT NULL, original_name text NOT NULL,
 created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS messages (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), match_id uuid NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
 sender_id uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 body varchar(2000) NOT NULL CHECK(length(trim(body))>0), created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS reports (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), reporter_id uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 reported_id uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 reason text NOT NULL CHECK(reason IN ('harassment','impersonation','stalking','threats','privacy','other')),
 details varchar(2000), status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','reviewing','resolved','dismissed')),
 created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS blocks (
 blocker_id uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 blocked_id uuid NOT NULL REFERENCES attendees(id) ON DELETE CASCADE,
 created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(blocker_id,blocked_id), CHECK(blocker_id<>blocked_id)
);
CREATE TABLE IF NOT EXISTS administrators (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), username citext UNIQUE NOT NULL,
 password_hash text NOT NULL, disabled boolean NOT NULL DEFAULT false, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS deletion_audit (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), event_id uuid, completed_at timestamptz NOT NULL DEFAULT now(),
 records_deleted jsonb NOT NULL DEFAULT '{}'::jsonb, files_deleted integer NOT NULL DEFAULT 0,
 status text NOT NULL CHECK(status IN ('completed','partial','failed')), notes text
);
CREATE TABLE IF NOT EXISTS admin_audit (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), administrator_id uuid REFERENCES administrators(id) ON DELETE SET NULL,
 action text NOT NULL, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS swipes_target_idx ON swipes(to_attendee,direction);
CREATE INDEX IF NOT EXISTS messages_match_time_idx ON messages(match_id,created_at);
CREATE INDEX IF NOT EXISTS reports_status_idx ON reports(status,created_at);
CREATE INDEX IF NOT EXISTS matches_a_idx ON matches(attendee_a,ended_at);
CREATE INDEX IF NOT EXISTS matches_b_idx ON matches(attendee_b,ended_at);
CREATE OR REPLACE FUNCTION moodi_pair_guard() RETURNS trigger AS $$
DECLARE ca text; cb text;
BEGIN
 SELECT category INTO ca FROM attendees WHERE id=NEW.from_attendee;
 SELECT category INTO cb FROM attendees WHERE id=NEW.to_attendee;
 IF ca IS NULL OR cb IS NULL OR ca=cb THEN RAISE EXCEPTION 'Only resident–visitor pairs are permitted'; END IF;
 RETURN NEW;
END; $$ LANGUAGE plpgsql;
DROP TRIGGER IF EXISTS swipe_pair_guard ON swipes;
CREATE TRIGGER swipe_pair_guard BEFORE INSERT OR UPDATE ON swipes FOR EACH ROW EXECUTE FUNCTION moodi_pair_guard();
