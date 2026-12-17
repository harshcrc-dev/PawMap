# PawMap Bengaluru — React V5

Map-first pet community platform: rescues, adoption, fostering, lost and found pets, pet showcases, community events, veterinary and welfare resources, and non-cash support. Organizations can apply for verification, host events, and review RSVP/volunteer requests. PawMap does not collect or distribute donations. The app map uses MapLibre GL with Protomaps vector tiles read directly from a `.pmtiles` archive, falling back to CARTO Voyager and then OpenStreetMap raster tiles.

## Run

Extract the ZIP, open the folder, then run:

```sh
npm install
npm run dev
```

Open the localhost URL printed by Vite. `npm run build` creates a deployable `dist/` directory. `preview.html` is a self-contained React demonstration (open in a browser; network access is still necessary for the map). The preview does not need npm and runs in local-only mode; the production app uses MapLibre GL while the standalone preview retains its lightweight raster-map renderer.

## Local mode (default)

- Ten clearly fictional sample cases and fictional author profiles. Browse without signing in. To post, create a local demo username and password (use a throwaway password). The demo uses salted PBKDF2 via Web Crypto; browser-local accounts are not a security boundary. Use localhost or HTTPS if the browser does not allow Web Crypto in a file preview.
- Required fields, explicit unknown choices, date/number constraints, account-linked author handle, posting consent, location validation and up to four compressed photos. Graphic images are hidden until explicitly revealed.
- Map marker placement, search, filters, clustering, native scroll, animated map camera, frame-limited dragging, responsive desktop/mobile UI, reduced-motion preferences.
- Global search suggests matching post details, public member profiles, and Bengaluru localities; shared mode also searches verified organizations. Selecting a locality filters listings and centers the map.
- Community categories are direct, grouped links in the map navigation, with a compact hub for recent activity, post/profile counts, applications, and organization links. Member names are not listed in the hub. Relevant searches and category views also offer optional foster, adoption, or event-host applications.
- Your posts can be edited, have their status and timeline updated, and be deleted with confirmation. Activity > Your posts shows all owned cases including closed cases.
- Posts, bookmarks and simulated assistance requests are saved in localStorage on that browser. Storage is bounded by browser quota. Use a local development server for predictable persistence. No real rescue notifications are sent.
- Animal locations are rounded to approximately 1 km before saving; only public welfare facilities may use exact coordinates. Do not submit private addresses, phone numbers, identifying information or real emergencies to this demonstration.

## Optional shared mode — Supabase

This source includes a basic multi-user posting backend integration (not a hosted or verified production deployment).

1. Create a Supabase project. In a new database, run `supabase/schema.sql`, `supabase/role-onboarding.sql`, then `supabase/profile-rewards.sql`. Existing deployments that already applied the earlier profile and onboarding scripts should run `supabase/profile-rewards.sql` to add avatar persistence, admin-managed profile badges, free post awards, and the leaderboard RPCs. Older V3 databases must complete the profile backfill described in `schema.sql` before applying its profile foreign key. The onboarding migration stores organization and role-applicant contact details privately; browser clients cannot query those private tables directly. Review and test policies before launch.
2. Enable email/password and Google sign-in in Supabase Authentication. Google signup and login use the same OAuth button. Create a Google OAuth client and set its authorized redirect URI to `https://<your-project-ref>.supabase.co/auth/v1/callback`; enter the client ID and secret only in Supabase's Google provider settings. Configure email confirmation and allowed site URLs.
3. Configure `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`, and `VITE_CARTO_API_KEY` as environment variables in Vercel's project settings (for local development, put them in an ignored `.env.local`). `VITE_PROTOMAPS_URL` is optional; the app defaults to the pinned Protomaps `.pmtiles` build. The app also accepts values through `public/pawmap-config.js`; environment variables take precedence. The CARTO key is only used as a fallback and is visible in browser tile requests by design: restrict it to your production and preview hostnames in CARTO's Basemaps dashboard. **Only use the public Supabase anon/publishable key; never put a service-role or secret key in frontend code or Vercel's client-exposed `VITE_` variables.**
4. Deploy the project on Vercel. The Vercel build reads the environment variables and the UI switches into shared mode, hiding fictional seed cases. Users sign in, publish and manage posts. Public users can browse without signing in. Feed refreshes every 30 seconds; it currently loads up to 1,000 latest posts.
5. Test with two real accounts: A publishes; B can read but cannot update/delete A's posts, including direct API requests. Verify persistence after refresh and on another device. Test Google/email signup, username changes and uniqueness, organization submission, private role applications, admin review, event publishing, RSVP/volunteer signup, and organizer review with real accounts. Confirm anonymous users and other applicants cannot read private contact details. Test RLS and email confirmation before public use.

### Community and organization workflows

- The Community hub and map category rail group discovery, community posts, organizations, and personal tools into clear, direct options; the `/community` page contains the detailed verified-organization directory, upcoming events, and organization application form. Organization applications collect a named contact, phone, email, operating address, PIN code, registration details, and experience.
- The same page accepts private applications to host events with a verified organization, foster, adopt, or offer pet products/services. Full addresses and phone numbers are exposed only to the applicant and authorized reviewers through protected RPCs; public directory entries show only service areas. Event-host approval grants organizer membership in the selected verified organization.
- Members can change their unique username and choose an illustrated animal avatar from their profile editor. Existing public post attribution is synchronized to the new handle.
- Profile badges are manually awarded or revoked only by authenticated admins through `/harsh`; the database verifies admin authority in every badge RPC. Any signed-in member may give one free, non-monetary award to another member’s post and change that award later. Post-award totals power the community leaderboard; admin badges never affect rank. No awards have cash value.
- Seller applications are limited to pet products and services, not live animal sales. PawMap does not process payments or transactions. Foster/adopter/seller applications are reviewed for eligibility; they do not themselves create case-specific adoption/foster matches or sales.
- Admins review organization and responsible-role applications at `/harsh/organizations`. Verification is an explicit manual decision; do not approve an applicant or organization without reviewing its information and legitimacy. Collect and retain private data only as needed for this review.
- Only active members of a verified organization with an organizer role can publish its events. Users can RSVP or volunteer; signups remain pending until an organizer confirms or declines them.
- Pet showcases, vet/service listings, and non-cash support requests are available as map post categories. Avoid publishing private addresses or personal contact details.
- Cash donations and payment processing are intentionally disabled. No money is collected, held, or disbursed by PawMap.
- Organization, RSVP, and role-application RPCs are available only after applying the SQL scripts above. The configured Supabase project has not been migrated or verified from this workspace; apply the migration and test its policies before enabling these workflows publicly.

### Private admin access

The `/harsh` route is only a sign-in entry point; authorization is enforced by Supabase RPCs and row-level security, not by the URL. Add these redirect URLs under Supabase Authentication → URL Configuration (replace the host):

- `https://YOUR_VERCEL_DOMAIN/`
- `https://YOUR_VERCEL_DOMAIN/harsh`
- `http://localhost:5173/`
- `http://localhost:5173/harsh` for local development

After signing up with the Google account that should administer the project, run this once in the Supabase SQL Editor, replacing the placeholder with that account's email:

```sql
update public.profiles p
set is_admin = true
from auth.users u
where p.id = u.id
  and lower(u.email) = lower('YOUR_ADMIN_EMAIL');
```

Confirm exactly one profile was updated. Do not put an email allowlist or service-role key in frontend code. Admins can hide/restore or delete posts and suspend/restore posting access. Suspension does not disable login or delete an account. The SQL schema restricts profile reads so admin/suspension flags are not exposed through public profile queries.

Shared mode stores compressed photos within post JSON for prototype simplicity. For a real launch, move photos to object storage with strict policies, moderate uploads, add geospatial indexing/pagination, abuse prevention and rate limiting, account recovery, case-specific messaging, notification delivery, expanded reporting/moderation, and restricted coordinate sharing where appropriate. Assistance requests/bookmarks remain local; this code does not dispatch rescuers or deliver adoption applications. Event signup requests are stored, but no external notifications are sent. Exact animal coordinates are intentionally not collected into the shared database. Do not use the product as an emergency service.

## Map and deployment

Vercel uses `npm run build` and serves the generated `dist/` folder. Add all three variables to the Vercel project's Production (and Preview/Development if needed) environment, then redeploy whenever the values change.

MapLibre GL reads Protomaps vector tiles with HTTP range requests from a single PMTiles archive, then falls back to CARTO Voyager (if configured) and OpenStreetMap raster tiles on errors. The default is Protomaps' public Source Cooperative mirror. Protomaps discourages cross-origin hotlinking for production, so copy the archive to your own object storage/CDN and set `VITE_PROTOMAPS_URL` before a public launch. The standalone preview requests real tiles but cannot render them if network access is blocked.

## Validation performed

Browser tests against the self-contained build: initial sample rendering, create a rescue with required fields, update the title, update status, inspect the stored data, delete with confirmation, switch adoption/support forms, select a map pin, zoom with tile requests, and mobile map/list/post navigation. No uncaught JS errors observed in those tests. The shared-mode sign-in/create/edit/delete client flows were also tested with a mocked API. Live Supabase, SQL/RLS execution, network tile imagery and npm production build were not verified in the restricted environment. See `THIRD-PARTY-NOTICES.txt` for bundled preview runtime attribution.

## V4 changes

- Map fills the entire viewport. Floating top search/account bar, side category rail (horizontal on mobile), optional case list, filters, and compact detail panels.
- Dark Matter map tiles from CARTO; proper OpenStreetMap and CARTO attribution. Check the tile provider's terms and arrange suitable production hosting before launching at scale.
- Account required to publish in either mode. Public profiles expose username, display name, bio, general locality, joined date, and post history with active/closed filters and outcome counts. Author links open profiles, and profile posts can be displayed directly on the map. No public email field.
- Local demo accounts and posts persist in the current browser. Production mode uses Supabase email/password and Google signup with username metadata. Only owners may edit posts or profiles. The backend schema binds author handles server-side.
- Tests: React transpilation and Chromium UI checks with simulated browser storage and crypto passed for full-viewport desktop/mobile layout, signup gate, demo signup, publishing a rescue, author links, profile edit, and hiding edit controls after logout. Real tile requests, live Supabase policies, actual Web Crypto in a secure browser context, and npm production builds were not verified in the restricted environment. Assistance/adoption requests remain local simulations.

## V5 — Atlas layout

The map occupies the full viewport with detached brand, search and account controls, a slim floating category rail, optional results, a near-black neutral palette and map-interactive desktop detail/profile panels. On mobile, case details and profiles open as bottom sheets. The production map uses MapLibre GL with Protomaps `.pmtiles` vector data, CARTO/OSM fallbacks, and a retry control. Wheel zoom is tuned for responsive navigation. Profile links use `#/u/username`, and users can search by username. Local profile links only work where the local account exists; shared profiles become accessible to other users after the Supabase deployment is configured. V4 local data and schema remain compatible.

V5 browser regression checks passed for full viewport coverage at desktop and mobile widths, collapsed initial feed, requests to both tile endpoints, signup-to-publish, username attribution, profile editing, owner-only UI, public profile deep links and username search. These checks used simulated browser storage and Web Crypto because direct file navigation was blocked by the test environment. The external tile requests were intercepted; actual imagery and a live Supabase backend remain unverified. No new production security or performance guarantees are implied.

The app's map renderer is MapLibre GL with Protomaps vector tiles loaded via PMTiles HTTP range requests, a CARTO Voyager fallback, and an OpenStreetMap raster fallback. Wheel zoom uses a moderated rate, the vector tile cache is bounded, and label fades are disabled for quicker visual response. The standalone `preview.html` still uses the original raster renderer and is not an exact rendering test for the production map.
