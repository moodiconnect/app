# Deploying MOODI-CONNECT (GitHub + Supabase + Render)

GitHub Pages and Supabase cannot run the Node/Express server. The setup is:
GitHub = code, Supabase = PostgreSQL database, Render (or any Node host) = runs the server, with a persistent disk for private images.

## 1. Supabase (database)
1. supabase.com > New project. Pick a region near the campus (e.g. Mumbai) and save the database password.
2. Project > Connect > **Session pooler** connection string (works over IPv4). Replace `[YOUR-PASSWORD]`; URL-encode symbols in it (`@` = `%40`).
3. Database settings > SSL configuration > download the CA certificate. Open it in a text editor; you will paste its contents into `PG_SSL_CA`.
4. Optional extra safety: Project settings > Data API > turn the Data API off. (`npm run db:init` also enables row-level security on every table and revokes public access.)
Free Supabase projects pause after a week of inactivity; use a paid plan for the event.

## 2. Render (server)
1. Render > New > Blueprint > connect this GitHub repo (uses `render.yaml`).
2. Fill the secrets it asks for: `DATABASE_URL` (the pooler string), `PG_SSL_CA` (certificate text), `ADMIN_USERNAME`, `ADMIN_PASSWORD` (16+ chars), `CAMPUS_LATITUDE`, `CAMPUS_LONGITUDE`.
3. Deploy. The pre-deploy step runs `npm run db:init` (creates tables, locks them down, creates the admin). If the logs show a certificate error, set `PG_SSL_REJECT_UNAUTHORIZED=false` only as a last resort.
4. Check `https://<service>.onrender.com/healthz` returns `{"ok":true}`, then open `/` and `/admin.html`.

## 3. Optional GitHub Pages landing page
Repo Settings > Pages > Source: GitHub Actions. Settings > Variables > add `APP_URL` = your Render URL. Run the "Landing page" workflow.

## 4. Before opening to participants
Test with two phones over HTTPS; set backup expiry in Supabase; read the hardening list in README.md.
