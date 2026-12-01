# Delivery 5a — Animations without the Hero

**Branch:** `feat/motion` · **Spec:** F7 (A2 to A5), section 6 (Parallel work) · **Design:** `V2_Motion`, `tokens.json → motion`, `V2_List_Collapsed`, `V2_Card`.

It runs in parallel with delivery 4 (`feat/responsive-web`). A1 (Hero) is left for `feat/motion-hero`, after the merge of 4. The first commit records this exception in the spec.

## What was done

- **A2, shimmer:** `SkeletonShimmer` holds the only shimmer `AnimationController` and sits once in `MaterialApp.builder`. Each `SkeletonBox` paints the band (white at 7 %, 105°) in the coordinates of that ancestor, so all of them on the screen are in phase. The controller runs only while at least one skeleton is mounted. Each frame repaints without rebuilding widgets. With "reduce motion" the skeleton is static.
- **A3, press and hover:** `PressableCard` scales to 0.97 on press (90 ms) and rises 4 dp on hover (160 ms). The focus ring moves with the card. Only what is painted moves: the area that receives the pointer stays fixed, so a card that rises does not escape the mouse. It does not change the card layout or the card file.
- **A4, collapsing header:** the header becomes a pinned `SliverPersistentHeader`:
  - the badge fades out over the first 40 dp of scroll;
  - the title scales from 48 to 22 pt and settles into a 64 dp bar;
  - a 1 dp divider appears;
  - on Web, the refresh button stays in the bar (D30);
  - heights are measured with the real text: with text at 200 % the header grows and so does the bar;
  - "reduce motion" follows D31.
- **A5, stat bars:** each bar fills from 0 to its value in 600 ms, staggered 40 ms from top to bottom. The horizontal scale of the fill is animated, inside the same bar. The number and what the screen reader announces are the final value from the start. With "reduce motion" the bar appears full.
- **Tokens:** `AppMotion` adds the press scale, the hover rise, the shimmer band and the badge fade distance.

`pokemon_detail_view.dart` and `pokemon_detail_hero.dart` were not touched. Of the detail, only `pokemon_detail_content.dart` changed, which gives each bar its position.

## Agent decisions

- **No counting numbers and no spring bounce**, although `V2_Motion` asks for them: D13 leaves them out. Also, counting the number would delay showing data that is already available (F7 criterion). The press returns with the standard curve.
- **The bars start on mount**, not "when the sheet settles": the sheet rise is not in F7.
- **D30 and D31** (refresh button in the collapsed bar; "reduce motion" in the header). Delivery 4 used D29 and was merged first: these were D29 and D30 and were renumbered when bringing in `main`.

## Tests and the infinite shimmer

The shimmer repeats, so `pumpAndSettle` does not finish on a loading state. The 16 `pumpAndSettle` calls in the app were reviewed (`app_navigation_test`, `app_motion_test`, `pokedex_view_test`). None runs with skeletons on screen: those that follow a load do so with the mocked repository already resolved. The 197 tests passed unchanged with the shimmer active in `App`. **No test had to be changed because of a hang.**

What did change:

- **`pumpApp`** wraps in `SkeletonShimmer`, like `App`. Without that, the view tests would never have exercised the shimmer. Its comment warns that a loading state is advanced with `pump(duration)`.
- **`pokemon_detail_view_test`:** "shows a static skeleton" becomes "shows a shimmering skeleton" and checks that the animation runs. "shows all data, static bars…" becomes "stat bars", and checks the stagger order. What they verified before is kept.

**When bringing in `main` with delivery 4** a test did hang: "nothing overflows at … with 200 percent text" (`pokemon_detail_view_test`), which 4 added. It did `pumpAndSettle` after scrolling, also on the detail loading state, and failed at all four sizes. For that state it now advances 2 s with `pump`, which is enough for the scroll to finish; the state with data still uses `pumpAndSettle`. It still verifies the same: no overflows while loading and with data, at the four sizes.

New tests (25):

- **Shimmer:** a single controller for all skeletons; it runs and stops with them; it paints the band; a loading state does not settle; with "reduce motion" or without an ancestor, the skeleton is static.
- **Card:** scales on press and returns; rises on hover and drops; receives the pointer where it was, when rising and when pressing the edge; the focus ring follows; instant change with "reduce motion".
- **Bars:** they fill, respect the stagger, show and announce the final value from the start, appear full with "reduce motion" and the length is proportional to the value.
- **Header:** expanded state; badge fade at 20 and 40 dp; title scaled and settled into the 64 dp bar with divider; refresh button in the bar, centered and working; "reduce motion"; text at 200 % at 390 dp.
- **Views:** the list and detail skeletons share the shimmer.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: format unchanged, analysis with no findings; app 248 (after bringing in `main` with delivery 4), client 71, cache 33, repository 53 |
| `fvm flutter build web --release` | Builds |
| Mutations (the behavior is undone and the test is run; code restored) | The matching tests fail in all of them: shimmer off (6 tests), shimmer with "reduce motion", touch area that follows the rise or the scale, card and bars with "reduce motion", bars without stagger, header with "reduce motion", header not pinned (4 tests) |

## What was not verified

- **Seeing the animations in a browser or a device:** headless Chrome with `--virtual-time-budget` returned blank screenshots, and Playwright and Puppeteer are not installed. They still need to be watched with `make run-web` and `make run`: shimmer smoothness, the feel of the press and the collapse, and hover with a real mouse.
- Real iOS, screen reader and keyboard.

## Out of this delivery

- **A1 (Hero):** goes in `feat/motion-hero`, from `main` after the merge of 4.
- **Conflict risk with delivery 4:** A4 changes `pokedex_header.dart` and one line of `pokedex_view.dart`. If 4 touches the header for the wide layouts, the branch that comes in second resolves the conflict.

## PR review

An independent, read-only agent reviewed PR #7 with the `pr-review` skill. It found nothing blocking or important. Its four minor remarks were fixed:

- **Shared phase without a test:** no test noticed whether each box swept its own band. Now `RenderSkeletonShimmer.debugBandCentre` gives the band center in global coordinates, and a test checks that two boxes at different positions have the same center.
- **Shimmer on covered routes:** the controller lives above the Navigator, so nothing silenced it. Now `SkeletonBox` stays static while its `TickerMode` is disabled.
- **Header measurement:** it now measures with the style that `Text` paints (the merged `DefaultTextStyle` and the system bold) and adds it to the memo key. It has no test: the test font ignores weight, so a test would not fail without the fix.
- **RTL:** the title and the button use `PositionedDirectional`, with a test.

All of them, except the measurement one, have a test that fails when they are undone. With text at 200 % in landscape the pinned bar can exceed 100 dp; this is left for the manual QA of delivery 6.

**PR observation (P3):** if "reduce motion" was turned on during the fill, the bars did not stop. `didChangeDependencies` returned with the animation running before checking the preference. Now it checks first and paints the bar full. `PressableCard` had the same case with press and hover, and now it jumps to the end. Each case has a test that fails without the fix. The header and the shimmer did not have it, because they check the preference on every build.

## Actual effort

| Type | Time |
|---|---|
| Automatic agent execution | From 2026-11-30 22:30:05 -03 (`date`, after reading the spec and the design; that reading was not measured) to 22:39:24 -03 (`date`, before writing this note) |
| Human work (direction and review) | To be filled in by Martín |
| Waiting | Web build (about 25 s), included in the time above |
