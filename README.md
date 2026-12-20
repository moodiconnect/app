# MOODI-CONNECT

**One Festival. One Connection.** A temporary, mobile-first campus festival connection application. Version 2.0 uses the revised peer-verification workflow: **campus geolocation is the only mandatory pre-discovery eligibility check; resident/visitor status is self-declared; after a mutual match, the two participants may privately exchange proof images and must both confirm before text chat unlocks.** There is no administrator approval of attendee IDs, selfies or categories.

> **Launch-critical warning:** The event opens 21 December 2026. This is a deployable source baseline, not a security-audited production service. Before inviting participants, configure the real campus geofence, deploy HTTPS, use a managed PostgreSQL service and private persistent encrypted storage, establish backup expiry, test the entire flow with test accounts, and obtain appropriate legal/privacy and event-safety review. Browser geolocation can be spoofed; geofencing is a location signal, not proof of identity or physical presence.

## Revised workflow

1. Participant accepts the mandatory agreement, confirms age 18+, chooses a unique User ID/password, display name and one category: Campus Resident or Festival Visitor.
2. The participant grants browser location permission. The server calculates distance from the configured campus centre and accepts only a reading within the radius with adequate reported accuracy.
3. Only recently geolocated profiles are eligible for discovery. Residents see visitors; visitors see residents. The backend and database constraints reject same-category swipes.
4. A mutual like creates a connection.
5. A private connection room opens. Either participant can send a resident ID, festival pass or other proof image directly to the other participant. Only the two members of that match can retrieve those images. Sharing is voluntary; the UI advises users to crop/cover unnecessary personal information.
6. Each participant independently presses **I have independently verified this person**. Text chat unlocks only after both participants confirm. This is *peer-confirmed*, not official, independently authenticated or guaranteed identity verification.
7. Either participant can unmatch, block or report. The application does not display exact coordinates, phone numbers or email addresses.

## What administrators can do

Administrators have separate credentials and can configure campus latitude/longitude/radius, review safety reports, inspect event/deletion status and trigger emergency shutdown. They **cannot approve attendee IDs, change participant categories, approve selfies or view private peer-verification images**. The administrator role is operational/safety oversight, not participant identity adjudication.

## Event window

The server uses UTC timestamps corresponding to:

- Opens: `2026-12-20T18:30:00Z` = 21 Dec 2026 00:00 IST.
- Closes (exclusive): `2026-12-24T18:30:00Z` = 25 Dec 2026 00:00 IST.

The full day of 24 December is included. The backend event gate rejects registration, login, location checks, discovery, matching, image sharing and chat outside the window. The event does not reactivate automatically. A background worker attempts application-level purge after expiry.

## Stack and deployment

- Frontend: HTML5, CSS3 and vanilla JavaScript (`public/`).
- Backend: Node.js 20+, Express (`server.js`).
- Database: PostgreSQL (`db/schema.sql`).
- Authentication: Argon2id password hashes and PostgreSQL-backed server sessions.
- Private peer image exchange: authenticated upload/retrieval endpoints; files stored outside the public web root.
- GitHub Pages: static preview only. GitHub Pages cannot run Express, PostgreSQL, server sessions, private uploads or scheduled expiry. For real operation, deploy the Node backend and PostgreSQL separately. Same-origin frontend/API hosting is recommended for session-cookie reliability.

## Local setup

```bash
cp .env.example .env
# Edit DATABASE_URL, SESSION_SECRET, PRIVATE_UPLOAD_DIR, campus coordinates,
# GEOFENCE_RADIUS_METRES and PG_SSL.
npm install
npm run db:init
npm run admin:create -- festival-admin 'a-unique-password-of-at-least-16-chars'
npm run check
npm start
```

Open `http://localhost:3000`. For production use HTTPS. Use a strong random `SESSION_SECRET` (32+ characters), database credentials with least privilege, firewall-restricted PostgreSQL, encrypted persistent volume, and a private upload directory not exposed by the static web server. Do not commit `.env`, real attendee data, uploaded proof images or database dumps.

## Geolocation design and limitations

- Browser geolocation is requested after login and before discovery.
- The server calculates Haversine distance using the configured campus centre/radius.
- The database stores reported accuracy, calculated distance, pass/fail and timestamp; it does **not** store submitted latitude/longitude.
- A successful location check is considered fresh for five minutes. The participant must recheck after expiry.
- Discovery and swipe endpoints enforce fresh location on both participants and opposite categories.
- Browser-reported GPS accuracy and coordinates can be manipulated by rooted devices, developer tools, emulators or location-spoofing software. This code does not implement cryptographic device attestation or independent anti-spoofing. If stronger assurance is needed, add a staffed campus QR/NFC check-in or trusted venue signal without collecting more location data than necessary.

## Peer verification images and chat gate

Images are accepted as JPEG, PNG or WebP up to 5 MB. They are stored in `PRIVATE_UPLOAD_DIR` and served only after authenticating a member of that exact match. Both participants may exchange images before text chat. Each confirmation is stored against the match and participant; chat APIs independently verify that both participants have confirmed. An unmatch closes the connection. A block closes any active match. The image upload endpoint validates MIME and basic file signatures, but production should additionally scan files for malware, re-encode images, strip EXIF metadata and apply storage encryption/key management. Do not treat a peer's decision as official identity verification.

## Safety and privacy

- Participation is voluntary; 18+ only.
- Do not pressure anyone to share identity documents. Participants should share only limited proof necessary to establish their stated festival status, preferably cropping/covering unrelated personal details.
- Meet in public, well-lit festival spaces. Respect boundaries. Keep a trusted person informed about meet-ups.
- Reports are sent to event administrators. Blocking and unmatching prevent further interaction through the platform.
- The operator does not guarantee another participant's conduct. This agreement does not waive non-waivable legal obligations or user rights.
- No exact location, phone number or email address is displayed to other participants.

## API overview

- `GET /api/status`
- `POST /api/register`, `POST /api/login`, `POST /api/logout`, `POST /api/recover`, `DELETE /api/account`
- `POST /api/verify/location`, `GET /api/me`
- `GET /api/discovery`, `POST /api/discovery/:id/swipe`
- `GET /api/matches`, `POST /api/matches/:id/confirm`
- `POST /api/matches/:id/images`, `GET /api/matches/:id/images`, `GET /api/matches/:id/images/:imageId`
- `GET/POST /api/matches/:id/messages`, `POST /api/matches/:id/unmatch`
- `POST /api/block/:userId`, `POST /api/report/:userId`
- Admin: `POST /api/admin/login`, `GET /api/admin/overview`, `PATCH /api/admin/event`, `PATCH /api/admin/reports/:id`, `POST /api/admin/shutdown`

## Automatic expiry and deletion

After the event closes, a backend worker attempts to remove messages, peer images metadata, confirmations, matches, swipes, reports, blocks, recovery codes, location-verification records, consent records and attendee credentials/profiles, and private files in the upload directory. A deletion audit records the application-level result. **This audit does not prove deletion from managed database backups, snapshots, hosting-provider volumes, infrastructure logs or disaster-recovery copies.** Configure those provider retention policies separately and retain confirmation. Do not claim complete deletion until all relevant providers confirm expiry/deletion. Any partial/failed application purge requires operator investigation.

## Production hardening still required

This source is not independently security audited. Before real participants use it: add CSRF protection appropriate to the hosting topology, MFA for administrators, image malware scanning and EXIF stripping, encrypted object storage or encrypted volumes with managed keys, stronger bot/device abuse controls, alerting and incident response, independent penetration testing, backup deletion confirmation and legal/privacy review. A browser geofence cannot guarantee physical presence. Do not market this as identity-verified dating.

## License

Apache License 2.0. See `LICENSE`.


## Updated live selfie + GPS gate (v2.1)

Discovery requires BOTH a successful server-side campus geofence calculation and a fresh front-camera selfie. The selfie must be captured and submitted within **5 minutes** of the successful GPS check. GPS verification and selfie freshness each expire after five minutes; users must repeat the GPS check and take another live selfie before continuing to discover or swipe. The selfie endpoint accepts JPEG camera-capture data only, stores it in private storage, and links its server timestamp to the qualifying GPS-verification record. The browser camera flow uses `getUserMedia` and a canvas capture; there is no gallery file picker on this screen.

This is a freshness/location signal, not robust proof of physical presence or identity. Browser GPS can be spoofed, and browser camera capture cannot by itself establish liveness or prevent virtual-camera/replay attacks. For stronger assurance, add independent anti-spoofing/liveness checks or in-person event controls. Do not describe participants as officially identity-verified: resident/visitor category is self-declared and peer confirmation after a match is voluntary.
