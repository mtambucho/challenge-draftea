# Intermediate delivery — Design v2: states by network case

**Branch:** `feat/design-v2-states` · **Origin:** design update of 2026-11-30 (`design/CHANGELOG.md`), requested by Martín between deliveries 3 and 4 · **Spec:** F1, F2, F3 (messages), F4 (large text), F6 (reduce motion).

Design v2 was uncommitted on `main` and travels in this branch.

## What was done

- **Failures:** sealed type `LoadFailure` with three cases (offline, no response, server) and a single `FailureClassifier`. The classifier also decides the saved data notice (`SavedDataNotice`). Only a no-response failure queries `NetworkStatus.isOffline()` (`connectivity_plus`), and only a system with no network at all gives "offline". If the plugin fails or takes more than 2 s, a network is assumed. Icon and color of each case in a single extension (D27).
- **Cubits:** they receive the classifier by constructor. The list checks the generation again after classifying, so a refresh still invalidates the failures in progress. The detail handles the 404 before classifying.
- **Full-screen states** (list and detail), **"load more" footer** (48 dp Retry) and **failed refresh notice** (floating snackbar, surface3, 32 dp disc, radius 20, 24 dp from the edge): texts and icon/color by case, copied from the design.
- **Saved data notice:** `SavedDataBanner` component with the two variants. It goes under the list header and as a pill to the right of the back button on the detail. It replaces the `NoticeBanner` of delivery 3, which had a single amber variant and on the detail sat between the hero and the content.
- **Refresh:** on Web, at any width, a 48 dp circular button to the right of the title. While refreshing it is disabled, "Refreshing" is announced and it shows a 20 dp lime spinner. On iOS and Android, only pull-to-refresh.
- **Reduce motion:** `AppMotion.resolve` (durations), `AppMotion.animationStyle` (snackbar) and a `ReducedMotionPageTransitionsBuilder` in the theme. The latter freezes the page transition at its final value and keeps the iOS back gesture.
- **Card:** minimum height of 212, never fixed. Sprite on top, in a clipped area, and label below in a `Column` (D28). The grid builds rows with `IntrinsicHeight`: a long name or scaled text makes the whole row taller.
- **Fix along the way:** `StateView` measured the text height at the full width and overflowed with long texts on short screens. Delivery 3 brought the same fix; its version stayed.

## Reconciliation with delivery 3

Delivery 3 (PR #5) was merged while this PR was open and solved the network cases in parallel, with enums per feature and `NetworkStatus.isOffline()`. `main` was merged into this branch:

- **From delivery 3 stays:** the cache and its policy, `Fetched` with the saved data signal, the notice rules (any saved page sets it, a successful refresh removes it, and "offline" becomes "couldn't update" when a page arrives from the network), `NetworkStatus.isOffline()`, the image cache, the in-memory database if it does not open and the `StateView` fix.
- **From this PR stays:** a single failure type and a single classifier for both features (D27), with a single notice enum. Also the view with icon and color by case, the two-variant banner, the snackbar, the Web button, the card and "reduce motion".
- **Tests:** those of the Cubits and the app are those of delivery 3, converted to the classifier. The case of "load more" discarded by a refresh while classifying was added; delivery 3 already covered the first page one. `NetworkStatus` adds the timeout.
- **Numbering:** delivery 3 used D26 (in-memory cache). Those of this PR become D27 and D28.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: format, analysis with no issues; after the merge with delivery 3: app 197, client 71, cache 33, repository 53 |
| `fvm flutter build web --release` | Builds, including the Wasm dry run |
| `fvm flutter build apk --release` | Builds: 51.1 MB APK (before 50.9), with `connectivity_plus`; the same Cupertino font warning, no error |
| Mutation: without the generation check after classifying the next page | The test of "load more" discarded by a refresh fails (before and after the merge); code restored |
| Headless Chrome, release, real API, iframe of 390 and 720 px | List with the refresh button to the right of the title; 4 columns at 720 with sprites above the label |
| Chrome with `MAP pokeapi.co 127.0.0.1:9` | "Can't reach the server" with amber dns icon (there is a network, no response) |

New tests: the classifier case by case (including timeout with and without network, DNS with network, server error without network) and `NetworkStatus` with each plugin result. In the Cubits: offline on first page, next page, refresh and detail, and that a 404 does not query the network. In widgets, looking for the exact text: each state, footer, banner and snackbar. Also the refresh button idle and busy, and its absence on mobile. Also 1, 2 and 3 columns with text at 200 %, the 163 dp card with a long name (text ×1 and ×2) with no overlap, and that "reduce motion" gives zero duration, a still page transition (Android and iOS) and a snackbar with no animation. Each reduce motion test has its control with animation.

Screenshots in `build/qa/design-v2/` (ignored by git).

## What was not verified

- Real offline (airplane mode) on a device: covered by classifier and Cubit tests.
- That the banner appears in the real app with stale data (24 h) or with no network: covered by the Cubit and view tests.
- Real iOS, screen reader and keyboard.

## Outside this delivery

- **Banner locations in landscape and desktop:** they arrive with the layouts of delivery 4. Desktop variant A is not implemented (D10).
- **Animations** (hero, sheet, shimmer, press, hover, header, bars): they belong to delivery 5 and use `AppMotion.resolve`. Today the app has no animations of its own. Progress spinners keep spinning with "reduce motion" because they report state, as in the system.

## PR review

An independent, read-only agent reviewed PR #6 with the `pr-review` skill. It found nothing blocking. Fixed:

- **The page transition changed the normal duration:** the "reduce motion" wrapper did not pass on the durations of each platform's builder, and every navigation took 300 ms (iOS uses 500). Now it passes durations and a delegated transition. With "reduce motion", the iOS back gesture still works, but the page does not follow the finger: it goes away on release.
- **The refresh button had two nodes for the screen reader** and the button was left with no name. Now the name ("Refresh" or "Refreshing") is on the button node.
- **Missing tests:** first page failure discarded by a refresh while classifying; detail closed during classification; transition durations by platform. Each test was confirmed to fail if its fix is undone.
- **`NetworkStatus`:** an empty list from the plugin or a query of more than 2 s are taken as "there is a network", so as not to say "offline" when the system does not report it.
- `StatBar` and the detail content use `AppBreakpoints.largeTextScale` instead of repeating 1.5.

Left as is: the minimum height of the cell with large text at one column (about 438 dp, because of the card ratio; it was already there), the grid children count rows for the screen reader, and the snackbar of a refresh launched on Web can be seen over the detail if it was opened in the meantime (it is non-blocking).

## Actual effort

| Type | Time |
|---|---|
| Automatic agent execution | Start: 2026-11-30 19:11:50 -03 (`date`, when adding the dependency; the earlier reading was not measured). End, with the Android build: 19:33:22 -03 |
| Merge with delivery 3 (agent) | Until 2026-11-30 21:52:23 -03 (`date`, after `make check` and the Web build); the start was not measured |
| Human work (direction and review) | To be filled in by Martín |
| Waiting | Web and Android builds included in the time above |
