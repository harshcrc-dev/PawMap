# PawMap Bengaluru — React V5

Map-first animal welfare platform: rescues, adoption, foster care, lost and found pets, welfare resources and community support. The map uses real geographic coordinates and CARTO Voyager raster tiles when a basemaps key is configured, with OpenStreetMap raster tiles as a no-key fallback. No schematic map is substituted if tiles are unavailable.

## Run

Extract the ZIP, open the folder, then run:

```sh
npm install
npm run dev
```

Open the localhost URL printed by Vite. `npm run build` creates a deployable `dist/` directory. `preview.html` is a self-contained React demonstration (open in a browser; network access is still necessary for the map). The preview does not need npm and runs in local-only mode.

## Local mode (default)

- Ten clearly fictional sample cases and fictional author profiles. Browse without signing in. To post, create a local demo username and password (use a throwaway password). The demo uses salted PBKDF2 via Web Crypto; browser-local accounts are not a security boundary. Use localhost or HTTPS if the browser does not allow Web Crypto in a file preview.
- Required fields, explicit unknown choices, date/number constraints, account-linked author handle, posting consent, location validation and up to four compressed photos. Graphic images are hidden until explicitly revealed.
- Map marker placement, search, filters, clustering, native scroll, animated map camera, frame-limited dragging, responsive desktop/mobile UI, reduced-motion preferences.
- Your posts can be edited, have their status and timeline updated, and be deleted with confirmation. Activity > Your posts shows all owned cases including closed cases.
- Posts, bookmarks and simulated assistance requests are saved in localStorage on that browser. Storage is bounded by browser quota. Use a local development server for predictable persistence. No real rescue notifications are sent.
- Animal locations are rounded to approximately 1 km before saving; only public welfare facilities may use exact coordinates. Do not submit private addresses, phone numbers, identifying information or real emergencies to this demonstration.

## Optional shared mode — Supabase

This source includes a basic multi-user posting backend integration (not a hosted or verified production deployment).

1. Create a Supabase project. Run `supabase/schema.sql` in its SQL Editor in a new database. The SQL creates posts and public profiles, required-field checks, unique usernames, signup and author-binding triggers, and row-level security policies: public read, authenticated insert, owner-only update and delete. Existing V3 databases require a profile backfill before applying the new foreign key. Use a fresh project for this demo. It also checks coordinate precision and payload size. Review and test policies before launch.
2. Enable email/password sign-in in Authentication. Configure email confirmation and allowed site URLs. Configure production email delivery as needed.
3. Configure `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`, and `VITE_CARTO_API_KEY` as environment variables in Vercel's project settings (for local development, put them in an ignored `.env.local`). The app also accepts these values through `public/pawmap-config.js`; environment variables take precedence. The CARTO key is visible in browser tile requests by design: restrict it to your production and preview hostnames in CARTO's Basemaps dashboard. **Only use the public Supabase anon/publishable key; never put a service-role or secret key in frontend code or Vercel's client-exposed `VITE_` variables.**
4. Deploy the project on Vercel. The Vercel build reads the environment variables and the UI switches into shared mode, hiding fictional seed cases. Users sign in, publish and manage their own posts. Public users can browse without signing in. Feed refreshes every 30 seconds; it currently loads up to 1,000 latest posts.
5. Test with two real accounts: A publishes; B can read but cannot update/delete A's posts, including direct API requests. Verify persistence after refresh and on another device. Test RLS and email confirmation before public use.

Shared mode stores compressed photos within post JSON for prototype simplicity. For a real launch, move photos to object storage with strict policies, moderate uploads, add geospatial indexing/pagination, abuse prevention and rate limiting, account recovery, real case-specific messaging, notification delivery, reporting/moderation, organisation verification, and restricted coordinate sharing where appropriate. Assistance requests/bookmarks remain local; this code does not dispatch rescuers or deliver adoption applications. Exact animal coordinates are intentionally not collected into the shared database. Do not use the product as an emergency service.

## Map and deployment

Vercel uses `npm run build` and serves the generated `dist/` folder. Add all three variables to the Vercel project's Production (and Preview/Development if needed) environment, then redeploy whenever the values change.

OpenStreetMap contributors provide the basemap. Public tile endpoints have usage rules and no guaranteed SLA. Before scaling, configure a compliant hosted tile provider or self-hosted tile infrastructure and consider a mature map SDK for full pinch-zoom/inertia. This build implements a custom Web Mercator raster camera with fractional zoom animation; it does not claim measured frame rates across devices. The public preview requests real tiles but cannot render them if network access is blocked.

## Validation performed

Browser tests against the self-contained build: initial sample rendering, create a rescue with required fields, update the title, update status, inspect the stored data, delete with confirmation, switch adoption/support forms, select a map pin, zoom with tile requests, and mobile map/list/post navigation. No uncaught JS errors observed in those tests. The shared-mode sign-in/create/edit/delete client flows were also tested with a mocked API. Live Supabase, SQL/RLS execution, network tile imagery and npm production build were not verified in the restricted environment. See `THIRD-PARTY-NOTICES.txt` for bundled preview runtime attribution.

## V4 changes

- Map fills the entire viewport. Floating top search/account bar, side category rail (horizontal on mobile), optional case list, filters, and compact detail panels.
- Dark Matter map tiles from CARTO; proper OpenStreetMap and CARTO attribution. Check the tile provider's terms and arrange suitable production hosting before launching at scale.
- Account required to publish in either mode. Public profiles expose username, display name, bio, general locality, joined date, and post history with active/closed filters and outcome counts. Author links open profiles, and profile posts can be displayed directly on the map. No public email field.
- Local demo accounts and posts persist in the current browser. Production mode uses Supabase email/password signup with username metadata. Only owners may edit posts or profiles. The backend schema binds author handles server-side.
- Tests: React transpilation and Chromium UI checks with simulated browser storage and crypto passed for full-viewport desktop/mobile layout, signup gate, demo signup, publishing a rescue, author links, profile edit, and hiding edit controls after logout. Real tile requests, live Supabase policies, actual Web Crypto in a secure browser context, and npm production builds were not verified in the restricted environment. Assistance/adoption requests remain local simulations.

## V5 — Atlas layout

The map occupies the full viewport with detached brand, search and account controls, a slim floating category rail, optional results, a near-black neutral palette and map-interactive desktop detail/profile panels. On mobile, case details and profiles open as bottom sheets. The map uses CARTO Voyager raster tiles with a retry control when `VITE_CARTO_API_KEY` is configured, otherwise it uses genuine OpenStreetMap raster tiles darkened with CSS; it never substitutes a synthetic map. Wheel zoom uses moderate fractional increments for responsive navigation. Profile links use `#/u/username`, and users can search by username. Local profile links only work where the local account exists; shared profiles become accessible to other users after the Supabase deployment is configured. V4 local data and schema remain compatible.

V5 browser regression checks passed for full viewport coverage at desktop and mobile widths, collapsed initial feed, requests to both tile endpoints, signup-to-publish, username attribution, profile editing, owner-only UI, public profile deep links and username search. These checks used simulated browser storage and Web Crypto because direct file navigation was blocked by the test environment. The external tile requests were intercepted; actual imagery and a live Supabase backend remain unverified. No new production security or performance guarantees are implied.
