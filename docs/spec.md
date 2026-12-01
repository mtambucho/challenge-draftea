# Spec — Pokédex (Draftea challenge)

**Status:** working specification used for implementation; formal approval of the complete document is not recorded. Individual deliveries and changes have been reviewed separately.
**Brief:** [challenge.pdf](challenge.pdf) · **Design:** [../design/README.md](../design/README.md) · **Decisions:** [decisions.md](decisions.md)

This document records the intended scope and behavior. Scope changes are recorded here; the approval status above does not imply that every criterion has been verified. **If this spec and the `design/` references differ, the spec prevails**; the behavior differences are recorded in D22.

## 1. Goal

A Flutter Pokédex for iOS, Android and Web (Chrome) that lists Pokémon from PokéAPI, shows their detail and lets the user see already visited data without a connection, within the limits declared in F3.

The brief asks for a small scope done well. That is why this spec separates what is **mandatory** (section 4) from the **optional polish** (section 5): the optional part is only done when the mandatory part is complete and verified.

## 2. Requirements from the brief

The acceptance criteria cite these identifiers.

| # | Requirement | PDF section |
|---|---|---|
| R1 | "Pokédex" screen with a list obtained from PokéAPI | Scope 1 |
| R2 | Each item shows name, identifier and image | Scope 1 |
| R3 | Loading, error and empty states | Scope 1 |
| R4 | Pagination | Scope 1 |
| R5 | Detail when selecting a Pokémon, with data from the detail endpoint | Scope 2 |
| R6 | Works online and offline with previously persisted data | Scope 3 |
| R7 | State management with Cubit (`flutter_bloc`) | Scope 4 |
| R8 | Runs on iOS, Android and Flutter Web (Chrome) | Scope 5 |
| R9 | Responsive: at least 2 layouts by width | Scope 5 |
| R10 | Landscape supported | Scope 5 |
| R11 | List with `GET /pokemon?limit={n}&offset={m}` | Endpoints A |
| R12 | Detail with `GET /pokemon/{id or name}/` | Endpoints B |
| R13 | Resolve the list image without firing hundreds of requests | Endpoints note |
| R14 | Repository or compressed file | Deliverable |
| R15 | README with instructions for mobile and web | Deliverable |
| R16 | README with the nine mandatory questions | README questions |

## 3. Architecture

Four layers. Each one depends only on the one below it.

| Layer | Responsibility | Location |
|---|---|---|
| Presentation | Draws the state and turns gestures into calls to the Cubit | `lib/<feature>/view/` |
| Logic | The Cubits coordinate the states of each feature and the interaction: what is loading, what failed, when to request another page | `lib/<feature>/cubit/` |
| Repository | Chooses between cache and network, applies the TTL, converts responses into domain models and translates failures into a closed set of errors | `packages/pokemon_repository/` |
| Data | Two clients: one makes the HTTP calls and validates the shape of the response; the other reads and writes local storage | `packages/pokemon_api_client/`, `packages/pokemon_cache/` |

- There are no layers that only delegate: no use cases and no interfaces with a single implementation.
- **State (R7):** feature state (data, loading, errors, pagination) is handled with Cubit. Ephemeral UI state (scroll position, focus, hover, animations) stays local in the widgets.
- **Injection:** `main` opens the local cache (`PokemonCache.open`), creates the HTTP client and the repository, and exposes it with `RepositoryProvider`. The Cubits receive the repository through the constructor. `main` also provides the image sources (`PokemonImages`, in `lib/app/images/`): the widgets ask it for the image of a URL and the artwork Cubit of the detail asks it whether an image loads (D44).
- **Network status:** knowing whether the device has any network uses a Flutter plugin (`connectivity_plus`), so it does not live in the packages. A small service in `lib/app/` wraps it; `main` creates it and the Cubits receive it through the constructor. It is only queried after a failure with no response, to choose the message (F3).
- **Persistence by platform:** the only thing that changes between platforms is where the database is stored: a file on mobile and IndexedDB on Web. `main` passes how to get the directory (`path_provider`), without distinguishing platforms; `pokemon_cache` chooses the storage for each platform, opens the database and applies the schema version (D25).
- The data and repository packages do not depend on Flutter. That does not guarantee they work on Web: it is verified by running the app in Chrome (section 7).

## 4. Mandatory scope

Each criterion is verified with an automated test or with a manual QA step from section 7.

### F1 — List (R1, R2, R3, R4, R11, R13)

**Content**

- Grid of cards with image, number (`#025`, at least 3 digits) and capitalized name.
- The data comes from `GET /pokemon?limit=40&offset=n`.
- The id is extracted from the `url` of each item and used to build the image URL: there are no additional requests to the detail endpoint. Each image is downloaded when its card enters the screen.
- The image is the SVG illustration of the Pokémon; if it does not exist or does not load, the official artwork; without either, a placeholder (D40).

**States**

- Loading the first page: skeletons.
- Error with no data to show: message and "Retry". The message distinguishes "no network", "could not connect" and "the server responded with an error" (see F3).
- Empty: "No Pokémon found", with a text that does not depend on the gesture ("Refresh to check again.").
- Error loading a next page: the loaded items are kept and a retry appears at the bottom.

**Pagination and concurrency**

- When the user gets near the end, the next page is requested. There are never two requests for new pages at the same time. Background updates of stale pages already on screen (F3, D39) are not counted: they run alongside and never block the next page.
- The offset advances only after a successful load. Retrying uses the same offset.
- No duplicate items appear.
- The end of the list is determined only by the server response (`next == null`). A page not being saved is never interpreted as the end: with no network, that page ends in the retry at the bottom.
- Refresh (pull-to-refresh on mobile, button on Web, also in a phone's browser) requests the first page from the network again:
  - while it lasts, the visible list is kept, with a progress indicator;
  - if it succeeds, the list is replaced by that first page;
  - if it fails, the visible list is kept and a non-blocking notice appears;
  - loads that were in progress are invalidated: their responses do not modify the list;
  - "load more" requests during a refresh are ignored, not queued.

### F2 — Detail and navigation (R5, R12)

**Content**

- The data comes from `GET /pokemon/{id}/`: artwork, number, name, types, height (m), weight (kg), the 6 base stats with their total and the abilities, marking the hidden one.
- The artwork is the animated 3D model of the latest games (Scarlet/Violet, otherwise Legends: Z-A) when the system reports a network and "reduce motion" is off. Otherwise, or if it does not load, the same still image as the list card (D40). If a network comes back while the detail shows the still image, the animated model replaces it on its own (D41).

**States**

- Loading, error with "Retry" (with the same message distinction as the list) and missing artwork (placeholder).
- Nonexistent Pokémon (the API responds 404): "not found" screen with a link to the list, no "Retry". This also applies if a saved detail existed (see F3).

**Navigation**

- Two routes declared with `go_router`: `/` (list) and, as a child route, `/pokemon/:id` (detail). Being a child, the list stays in the stack below the detail and is not unmounted.
- The browser URL reflects the visible screen.
- Browser back and forward move through list and detail.
- Opening or reloading a detail URL works without having gone through the list.
- A parameter that is not a positive integer (`/pokemon/abc`, `/pokemon/0`) and any unknown route show "not found" with a link to the list.
- The app's back button always leads to the list, also when the detail was entered directly.
- When returning from the detail during the session, the list keeps its items and its scroll position, both with the app's button and with browser back. The items are kept by the list Cubit, which lives above the router; the scroll, by the screen that stays mounted. It is not kept after reloading the page or restarting the app.

### F3 — Offline and cache (R6)

These are three different capabilities, with different guarantees per platform:

| Capability | iOS and Android | Web |
|---|---|---|
| **1. Data** already visited available without network | Yes | Yes |
| **2. Images** already seen available without network | Yes, within the limits below | Yes in Chrome, within the limits below |
| **3. Opening the app** without network | Yes | Yes in Chrome, after a visit with network |

**Scope on Web:** a custom service worker (`web/pokedex_sw.js`, D38) stores the application, the Flutter rendering engine and the images already seen. After a visit with network, the app can be opened or reloaded without network, also by going directly to the URL of a visited detail. Limits:

- A first visit with network is needed, in a secure context (HTTPS or `localhost`) and in a browser with service workers.
- It is browser storage: the browser can clear it if it needs space, and the user can clear it by deleting the site data. Persistent storage is not requested.
- It is verified in desktop Chrome. Safari, Firefox and a real phone were not verified (section 9).
- Requests to `pokeapi.co` do not go through the service worker cache: the data remains the repository's responsibility.

**Data**

- The list pages and the visited details are saved, with `sembast`: a file on mobile and IndexedDB on Web.
- Page: key = offset (the page size is fixed, 40). It stores the list of `{id, name}`, whether there are more pages and the fetch date.
- Detail: key = id. It stores the fields that are shown and the fetch date.
- The database has a schema version number.

**Images**

- Mobile: `cached_network_image` stores each downloaded image as a file in the app's cache directory, capped at 2,000 files and 30 days. The list SVGs are stored in the same cache. The operating system can clear that directory if it needs space.
- Mobile and Web: the animated model of the detail is never stored on disk; without a network the detail shows the still image of the list (D41).
- Web: the service worker stores each downloaded image (list SVG and artwork, not the animated model), with a target of 2,000 images. Cleanup deletes the oldest stored entries in batches: between cleanups the cache can exceed the target, and concurrent writes can also affect the count. This is not a strict maximum. It only stores complete and valid responses. An image never seen shows the placeholder without network.

**Policy: cache-first with a 24 h TTL; stale data is shown at once and updated in the background**

| Situation | What happens | What the user sees |
|---|---|---|
| Saved and fresh data | The network is not used | The data |
| Saved and stale data | The saved data is delivered at once; the network is tried in the background with a 10 s timeout | The saved data at once, with no notice and no "updating" indicator. Then the new data replaces it in place or, if the update failed, the same data gets the saved-data notice. A 404 on a detail shows "not found" |
| No saved data | Network | Loading; then the data or the error state |
| Refresh | Forces the network for the first page, without showing the saved page first, and cancels pending background updates | What is described in F1 |

Rules:

- Only a **valid** remote response (HTTP 200 with the expected shape) replaces the saved entry. A network or validation failure keeps the last valid data.
- If writing to the cache fails, the valid remote response is shown anyway.
- **A 404 takes precedence over saved data.** If, when updating a stale detail, the server responds 404, "not found" is shown and the saved entry is deleted. On any other failure, the saved data is used as a fallback: transport failures, HTTP errors (5xx and also other 4xx, such as a 429 for too many requests) and invalid responses.
- **Between simultaneous requests for the same data, the write order is not guaranteed.** The response of the request that finished last may end up saved, even if it started earlier. The screen at that moment is not affected, because it shows what its request returns and not what is saved; a later visit may read the entry that remained. In the detail, this includes that a 404 may not leave the entry deleted if another request for the same detail responds 200 afterwards, or that a late 404 may delete a freshly saved detail. It is an accepted limitation (D36).
- **The app says "offline" only when the system reports it.** If a request fails with no response, the device's network status is queried (`connectivity_plus`; on Web, `navigator.onLine`). A failure with no response while a network is available does not prove a lack of connection: the server may be down or there may be a captive portal. Four cases:
  - no response and the system reports there is no network at all (airplane mode, WiFi and data off): the design's "offline" states ("No signal in the tall grass" in the list, "Not in your saved Pokédex" in the detail);
  - no response with a network available (connection error or timeout): "Can't reach the server", with "Check your connection and try again.";
  - the server responded with an error or with invalid data: the design's titles ("Our Pokédex took a tumble" in the list, "This one got away" in the detail);
  - 404 in the detail: "not found".
- The saved data notice says "Offline — showing saved data" if the system reports there is no network, and "Showing saved data — couldn't update" in any other case.
- The network status is not used to decide whether to attempt a request: only to choose the message after a failure. It was implemented in delivery 3; the `feat/design-v2-states` branch concentrated the rule in a single classifier shared by the list and the detail (D27).
- An **incompatible** schema change (for example, changing the page size) raises the version and clears the cache at startup. That removes everything available without connection until it is visited again. Adding an optional field with a default value is compatible and does not delete anything.
- Refresh updates the first page; the following ones follow the normal policy and may come from the cache if they are fresh.
- **Stale data is shown at once and updated in the background (D39).** For a stale entry the repository delivers two results: the saved data, then the outcome of the network request (new data, the saved data flagged as stale, or the error). Fresh entries, missing entries and refresh deliver one result.
- In the list, a stale page (the first or a later one) is shown at once, and the next page can be requested before its update arrives. A successful update replaces that page's items in place; ids already elsewhere in the list are dropped, so ids stay unique. It changes whether there are more pages only if that page is still the last one loaded. A failed update keeps the items and sets the saved-data notice.
- If the background update of a stale detail gets a 404, the screen goes from the saved detail to "not found" and the saved entry is deleted.
- A refresh cancels pending background updates: their results never change the list. If the refresh fails after cancelling them, the list keeps the saved-data notice, because those pages could not be updated. Leaving a screen stops listening to its update, but the request still completes: a valid response is saved and a 404 deletes the entry.

### F4 — Responsive, Web and landscape (R8, R9, R10)

The layouts depend on the **available width**. Orientation is not queried: a phone in landscape gets the layout that corresponds to its width.

**List**

| Width | Columns | With text scaled above 1.5 |
|---|---|---|
| Less than 600 dp | 2 | 1 |
| 600 to 839 dp | 4 | 2 |
| 840 to 1199 dp | 5 | 3 |
| 1200 dp or more | 6, with the content limited to 1280 dp | 3 |

**Detail**

| Width | Layout |
|---|---|
| Less than 600 dp | Stacked: hero on top, content below, all in a single scroll |
| 600 dp or more | Side by side: hero on the left, scrollable content on the right |
| 840 dp or more | Side by side, centered and limited to 1120 dp |

A typical phone in landscape exceeds 600 dp and therefore gets the side-by-side layout. A narrower one gets the stacked layout, which remains usable because everything scrolls.

**Criteria**

- Rotating or resizing does not lose the state or the scroll position.
- The app does not lock the orientation.
- Nothing is cut off or covered by the notch or the system bars.
- On Web with mouse and keyboard: hover on the cards, visible scrollbar, and everything can be used with the keyboard (Tab moves through cards and buttons, Enter or Space activate, the focus is always visible).

**Mobile web**

This is the Web app opened in a phone's browser. The mobile web flow was checked in desktop Chrome using Android touch-device emulation, not on a physical Android phone. Safari on iOS is not verified (section 9).

- It gets the layout that corresponds to its width, the same as the native app: there is no separate code branch for mobile web.
- Refresh is with the button next to the title, not with pull-to-refresh (design: `V2_List_Web`).
- With a touch screen there is no hover; the card shows the pressed state.
- Nothing is covered by the browser bars when they appear or hide during scroll.
- The 48 × 48 dp touch targets (F6) apply here too.

### F5 — Design system

Visual elements that are not specific to a screen live in `lib/design_system/` and are reused.

- **Tokens**, taken from [`design/tokens.json`](../design/tokens.json): colors (including the 6 list tints and the 18 type colors), typefaces and text scale, spacing, radii, animation durations and breakpoints.
- **Theme:** a single `ThemeData` built with those tokens. The widgets read colors and text styles from the theme.
- **Texts:** the fixed UI texts are in `lib/l10n/arb/app_en.arb`. The Cubits emit states, not texts.
- **Reusable components**, created when a screen first needs them: skeleton, pressable card (press, hover, focus), state view (icon, title, text, button), saved data notice, responsive grid, type pill and primary button.

What goes where:

| Type of value | Where it lives |
|---|---|
| Shared visual constants (color, typography, spacing, radius, duration) | Tokens |
| Measurements specific to a layout (hero height, card ratio) | Named constant in the widget file |
| Remote data (Pokémon names, types, abilities) | Shown with formatting; they do not go in the texts file |
| Generated code (localizations) | Outside these rules |

The rule is enforced in the review of each PR. The automatic check is optional (P8).

### F6 — Accessibility and performance

These are concrete checks. Full WCAG AA conformance is not claimed.

- Each card is announced with name and number; decorative images and watermarks are left out of the screen reader.
- Icon-only buttons have an accessible name.
- Touch targets measure at least 48 × 48 dp.
- With the system text at 200%, the list and the detail do not cut off or overlap text.
- The text color pairs use the values from `tokens.json`, which declares their contrast. Three pairs are checked with an external tool: primary text, secondary text and text on a type pill.
- With "reduce motion" active, no animation of the app's own runs (section 5): the change is instant.
- The lists build only the visible items. No blur or large shadows are used.
- **Images on mobile:** they are decoded at the size they are shown.
- **Images on Web:** that decoding adjustment does not apply. The mitigation is the source: the list uses the SVG, of 15 to 60 KB, and the large artwork only for the Pokémon without an SVG (D40).

## 5. Animations and optional polish

### F7 — Animations (mandatory)

The design's animations ([`V2_Motion`](../design/source/V2_Motion.dc.html) and `tokens.json → motion`) are part of the mandatory scope (D13). They are done in delivery 5, in two PRs (see section 6, Parallel work), before the README and the QA.

| # | Animation | Estimate |
|---|---|---|
| A1 | The Pokémon comes out of the Poké Ball when opening the detail. The Poké Ball waits in the place of the artwork while it loads, and always at least until the page transition ends and 700 ms more, so the opening is seen even with the artwork in the cache. When the artwork is ready, it opens into two halves, a burst of light comes out (flash and orbs), the Pokémon appears growing as a white silhouette that takes on its colors, and a ring and some star sparkles close the animation. It replaces the sprite's `Hero` transition (D32) | 20 min |
| A2 | Shimmer on the skeletons, with a single shared controller | 15 min |
| A3 | Animated press and hover on the cards (scale and elevation) | 15 min |
| A4 | Large "Pokédex" header that collapses on scroll | 20 min |
| A5 | Stat bars that fill when entering the detail | 20 min |

The basic press, hover and focus states (color change, border and ring) do not depend on this section: they are in F4 and F5.

### Optional polish

Nothing in this subsection is a condition for being done. It is done with the available time, reserving first the time for the README and the QA. Whatever is not reached goes to "Pending" in the README.

| # | Polish | Estimate |
|---|---|---|
| P3 | CI in GitHub Actions: format, analysis and tests of the app and each package | 15 min |
| P4 | Full offline on Web: a service worker that stores the application and the images, so it can be reopened without network. **Done** in `feat/web-offline` (F3, D6, D38; note `docs/features/08-web-offline.md`) | 1 to 2 h, with risk |
| P8 | Test that fails if a literal color appears in a screen, limited to colors to avoid false positives | 20 min |

Criteria for every animation:

- Only position, scale and opacity are animated.
- Durations and curves come from the tokens.
- With "reduce motion" active it does not run: the change is instant.
- It does not block interaction or delay showing data that is already available. One exception: the artwork waits for the A1 minimum wait (D32); the text, types and stats do not.

## 6. Deliveries and time

One branch and one PR per delivery. Each delivery leaves a short note in `docs/features/` (what was done, how it was verified, what was left out); the folder is created with the first one.

| # | Branch | What it delivers | Estimate |
|---|---|---|---|
| 0 | `chore/project-setup` | Project, the three packages, tokens, theme, fonts, texts file and a single verification command | 1 h |
| 1 | `feat/pokedex-list` | F1 | 1.75 h |
| 2 | `feat/pokemon-detail` | F2 | 1.25 h |
| 3 | `feat/offline-cache` | F3 | 1.5 h |
| 4 | `feat/responsive-web` | F4 (including mobile web) and F6 | 1.5 h |
| 5 | `feat/motion` (A2 to A5) and `feat/motion-hero` (A1) | F7 (animations) and, with the available time, the optional polish | 1.5 h, plus the polish |
| 6 | `docs/readme-and-qa` | README and manual QA from section 7 | 1.25 h |
| | | **Mandatory** (deliveries 0 to 6, without the optional polish) | **9.75 h** |

**Intermediate delivery `feat/design-v2-states`** (requested by Martín on 2026-11-30, between deliveries 3 and 4): it incorporates the v2 design update (`design/CHANGELOG.md`): a single failure classifier, states, footer, saved data notice and failed refresh notice with the icon and color of each case, refresh button on Web, card with a minimum height and page transitions without animation with "reduce motion". It does not change the scope: it adjusts what was done in delivery 3 to the new design and prepares delivery 5 (centralized durations). The notice locations in landscape and desktop arrive with the layouts of delivery 4.

**Intermediate delivery `feat/list-svg-artwork`** (requested by Martín on 2026-12-01, after the deliveries): the list image changes from the pixelated sprite to the SVG illustration, with the official artwork as fallback (D40). It does not change the scope: R2 and R13 are still met, with no additional requests to the API. It goes before the animated image of the detail, which is a separate PR.

**Intermediate delivery `feat/pokeball-min-wait`** (requested by Martín on 2026-12-01): the Poké Ball of A1 always waits until the page transition ends and 700 ms more before opening, so the opening is seen with the artwork in the cache (D32). It also carries the review fixes of `feat/list-svg-artwork`.

**Intermediate delivery `feat/detail-animated-artwork`** (requested by Martín on 2026-12-01): the detail shows the animated 3D model when there is a network, and the still image of the list card otherwise, reloading the animation when a network comes back (D41).

**Intermediate delivery `test/critical-flow-and-web-offline`** (requested by Martín on 2026-12-01): an integrated test of the critical flow (list → detail → restart without network) and automated tests of the Web service worker, its offline start and its updates between versions (D45; rows 6 and 7 of section 7). It does not change the scope: it automates checks that section 7 did by hand.

**Timebox:** the maximum of one day of effective development set by the challenge is respected. The estimates are indicative and do not set an additional hour limit. The real time spent is recorded. Functional requirements, tests and documentation are prioritized; visual polish is done with the available time.

**Order:** deliveries 0 to 4 cover everything the brief requires and are verified before closing the animations: A1 waits for the merge of 4 (see Parallel work). Delivery 6 (README and QA) has its time reserved: neither the animations nor the polish consume it.

**Parallel work:** the deliveries depend on one another and each one waits for Martín's review, so they go in sequence. There are two exceptions. The first is the cache package (delivery 3), which does not touch the interface and could advance while delivery 2 was being reviewed. The second is delivery 5, which is split into two PRs (Martín's decision, 2026-11-30). `feat/motion` carries A2 to A5 and advances in parallel with delivery 4, because it does not change the layout of the detail or of the card: A3 and A5 animate scale, opacity and fill inside the existing components. `feat/motion-hero` carries A1, branches from `main` after the merge of 4 and is the last part of the delivery, because A1 has to work in the stacked layout and in the side-by-side one. The merge order between 4 and `feat/motion` does not matter; the branch that goes in second brings in `main` and passes `make check` before the merge.

**Time log:** each note in `docs/features/` records the real effort of its delivery, distinguishing human work (direction and review), automatic agent execution and waiting. The README publishes that data together with the preparation time (analysis, spec, design, AI setup), declared separately. It is not claimed that Draftea excludes any of those parts from the allowed day.

## 7. Test plan

**Automated, by priority**

| # | What | Cases |
|---|---|---|
| 1 | Repository | Fresh data (does not use the network); stale with network (replaces); stale without network (returns the saved data and flags it); absent with and without network; invalid response (keeps the previous data); write failure (still returns the remote data); 404 with a saved detail (throws "not found" and deletes the entry); schema version change |
| 2 | List Cubit | First load; next page; error and retry with the same offset; end of the list; no duplicates; refresh that invalidates a load in progress; "load more" ignored during a refresh; failed refresh that keeps the items; failure with no response with and without network according to the system; stale pages shown at once and updated in place, refresh cancelling their updates (D39) |
| 3 | Detail Cubit | Success, error, not found, saved data after a failure; failure with no response with and without network according to the system ("offline" or "could not connect" message); stale detail shown at once, then replaced, with the notice or "not found" (D39) |
| 4 | Parsers | Local fixtures taken from real responses: normal page, last page, detail with one and with two types, null optional fields (no artwork), response with invalid shape, id extracted from the `url` (including an id greater than 10000) |
| 5 | Widgets | List in loading, error, empty and with data; the "Retry" button calls the Cubit; number of columns at each width |
| 6 | Critical flow (D45) | Every layer of the app wired as in `main`, with only the HTTP transport, the connectivity, the clock and the images faked: list → detail → back without asking again; a restart a day later without network shows the saved list and detail with the notice, the "offline" state for an unvisited detail and loads it with "Retry" once the network returns; a network with no Internet is not reported as offline. Headless in `make check`; the same test on a device (`integration_test/`) |
| 7 | Web service worker (D45) | In Node: what each kind of request gets (app network-first, engine, fonts and images cache-first, PokéAPI and the animated model untouched), what is stored and what is not, the image cap, the first-visit warm-up, a new build, a `VERSION` bump. In Chromium against a release build: the app starts with the server down, also on a detail URL; a new build is served online and kept for the next offline start; a `VERSION` bump deletes the old caches and the app still starts offline |

**Manual QA** (delivery 6; the result is noted in the README)

- **Mobile, persistence** (Android and iOS): load two pages, go through all their cards and wait for the images to show; open a detail and wait for the artwork; kill the process; turn on airplane mode; reopen. The 80 items show with their images and the visited detail with the still image of its card, not the animated model. Turning airplane mode off with the detail open, the animated model replaces it. Continuing to scroll shows the retry at the bottom, not the end of the list. An unvisited detail shows the "offline" state ("Not in your saved Pokédex").
- **Mobile, network with no response:** with WiFi connected to a network with no Internet access (or with `pokeapi.co` blocked), an unvisited detail shows "Can't reach the server", not the "offline" state.
- **Web, persisted data:** load two pages and a detail; reload with network. The network panel shows no requests to `pokeapi.co/api` for that data.
- **Web, offline with the app loaded:** load two pages and a detail; turn on "Offline" in DevTools without reloading. It is possible to go back and forth between the list and the visited detail; an unvisited detail shows the "offline" state.
- **Web, opening without network** (release build, static server): load two pages going through their cards and open a detail; turn on "Offline" in DevTools, stop the server and reload. The app starts, the list shows the saved items with their images and the visited detail opens with the still image of its card, also by pasting its URL; it does not request the animated model. An unvisited detail shows the "offline" state. With network again, the server version is loaded. No request to `pokeapi.co/api` appears as answered by the service worker.
- **Web, navigation:** scroll the list, open a detail and go back with the app's button: same scroll. Repeat with browser back and forward. Paste the URL of a detail in a new tab and use the back button; reload on the detail; `/#/pokemon/abc`; `/#/pokemon/99999`; unknown route.
- **Resize** of the window going through the four widths, with the list scrolled.
- **Mobile web:** delivery 4 checked list, refresh, detail, app and browser back, and landscape in desktop Chrome with Android touch-device emulation. A physical Android phone, its system back gesture and changing browser bars remain to be checked.
- **Landscape** on a phone: list and detail.
- **Text at 200%** in list and detail.
- **Screen reader** (TalkBack or VoiceOver) going through a card and the detail.
- **Keyboard on Web:** open a detail and go back without using the mouse.
- **Reduce motion** turned on in the system: list and detail without animations.

## 8. README (R15, R16)

The README is complete when it has:

- [ ] How to run on Android, iOS and Web, with the Flutter version.
- [ ] **Architecture and scalability:** the four layers and why they scale, including Web.
- [ ] **Timebox trade-offs:** the decisions in [decisions.md](decisions.md) that cut scope, with the real times.
- [ ] **State and side effects:** the flow interface → Cubit → repository → clients, and how coupling is avoided.
- [ ] **Offline and cache:** what is saved, keys, version, TTL, how saved data is resolved against remote data, and the limitations on Web.
- [ ] **Flutter Web:** responsive, navigation, performance, desktop interaction, mobile web, limitations and how they would be mitigated.
- [ ] **Quality:** three clean code decisions, each with a file from the repo as an example.
- [ ] **Testing:** what was tested and why, and which tests would be added first.
- [ ] **Git:** commit granularity, message convention, one branch and one PR per delivery.
- [ ] **Pending:** the prioritized list from section 9, with how each one would be implemented.
- [ ] Assumptions, and how AI was used.

## 9. Out of scope

**Prioritized pending items** (the ones the README asks for):

1. Offline on Web, what is missing from the optional P4 (already done): verify it in Safari, Firefox and a real phone; request persistent storage (`navigator.storage.persist()`); and a notice when there is a new version of the service worker.
2. Goldens of the states. The integration test of the flow list → detail → no connection is done (D45); what remains is running it in CI on an emulator and in a browser.
3. Stale data at once while it updates: done (D39). What remains is an "updating" indicator if the design adds one, and a way to refresh a detail, or a page after the first, on demand.
4. Search by name.
5. Spanish in the interface and a light theme.

**Other exclusions:** verification in Safari on iOS and mobile web on a physical Android phone (the Android flow was checked with desktop Chrome emulation) · favorites · species data and evolutions · routes with code generation · automatic PR review in GitHub Actions · two fine animation details from the design (counting numbers, physical bounce on release; the cross-fade from sprite to artwork no longer applied with D32) · the optional polish that does not get done · the design's 150 ms fade with "reduce motion" (D22).

## 10. Assumptions

| # | Assumption | Status |
|---|---|---|
| S1 | The brief's "maximum 1 day of effective development" is respected; it does not specify hours. The estimates are indicative and do not set a limit of their own; the real time is recorded | Confirmed |
| S2 | The brief does not say which activities count within the day. Preparation is declared separately, without claiming it is excluded | Confirmed |
| S3 | Full offline on Web (optional P4) was done with a custom service worker. It is guaranteed in Chrome and after a visit with network; the limits are declared in F3 | Confirmed |
| S4 | The app says "offline" only when the system reports there is no network; on a failure with no response while a network is available it uses "Can't reach the server" (F3) | Confirmed |
| S5 | Code, commits, README and documentation in English; interface in English. The documentation moved from Spanish to English on 2026-12-01 | Confirmed |
| S6 | The "empty" state exists and is tested, although PokéAPI does not produce it in practice | Confirmed |
| S7 | The detail uses only `GET /pokemon/{id}/`; no other endpoints are queried | Confirmed |
| S8 | The brief's "Web (Chrome)" includes Chrome on a phone: mobile web was checked in delivery 4 using Android touch-device emulation in desktop Chrome; a physical Android phone and Safari on iOS remain unverified | Confirmed |

## 11. Definition of done (for each delivery)

1. It meets the acceptance criteria of its feature. The animations (F7) are mandatory; the optional polish is not a condition for being done.
2. The verification command passes: format, analysis and tests of the app and each package.
3. It has its note in `docs/features/`, with the real effort, and, if there was a trade-off, its entry in `decisions.md`.
4. Martín read the summary and approved: only then is it committed and the PR opened.
5. Martín does the merge. **Nothing enters `main` without his approval.**
