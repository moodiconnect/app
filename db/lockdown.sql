-- Session table (same shape connect-pg-simple creates) so it exists before the lockdown below.
CREATE TABLE IF NOT EXISTS user_sessions (sid varchar PRIMARY KEY, sess json NOT NULL, expire timestamp(6) NOT NULL);
CREATE INDEX IF NOT EXISTS "IDX_session_expire" ON user_sessions(expire);
-- Supabase exposes public-schema tables through its Data API using the public "anon"/"authenticated" roles.
-- This app talks to the database only through its own server, so close that door on every table.
DO $$
DECLARE t record;
BEGIN
  FOR t IN SELECT tablename FROM pg_tables WHERE schemaname='public' LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t.tablename);
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname='anon') THEN EXECUTE format('REVOKE ALL ON public.%I FROM anon', t.tablename); END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname='authenticated') THEN EXECUTE format('REVOKE ALL ON public.%I FROM authenticated', t.tablename); END IF;
  END LOOP;
END $$;
