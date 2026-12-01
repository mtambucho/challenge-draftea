# Delivery 4 — Responsive, Web and accessibility

> Historical delivery note. The local packages were later moved to `lib/data/` and their tests to `test/data/`; current commands are `make check`, `make test-web` and `make build-web`. See [delivery 19](19-inline-data-packages.md).

**Branch:** `feat/responsive-web` · **Spec:** F4 (including mobile web) and F6.

## What was done

- **Detail by width** (`PokemonDetailLayout`): below 600 dp, stacked with a single scroll, as before. From 600 dp, hero on the left (44 % of the width, up to 460 dp) and a sheet with its own scroll on the right; the sheet overlaps the hero by 32 dp with a rounded edge, as in `V2_DetailLandscape`. From 840 dp, the same layout centered and capped at 1120 dp (D29). It depends only on the width given by `LayoutBuilder`.
- **Side hero** (`PokemonDetailSideHero`): 160° gradient, giant number at the bottom left and artwork centered. The artwork shrinks with `FittedBox` and never grows, so a short window does not crop the image or the "Artwork unavailable" notice.
- **Scroll on rotate or resize:** the same scroll is kept with a `GlobalKey` when crossing 600 dp, even during a gesture or inertia. It also keeps its `PageStorageKey`.
- **Saved data notice:** stacked, it stays to the right of the back button. Side by side, it goes above the sheet, outside the scroll: it stays visible and does not cover content (D29).
- **Loading skeleton** with the same layout by width. The back button lives outside the responsive layout and keeps focus when data arrives, when loading fails and when crossing 600 dp.
- **Scrollbar always visible on desktop Web** (`V2_WebStates`: 6 dp, #8E8DAB, 10 dp on hover), in the theme. Flutter builds it only on desktop platforms; it does not appear on a phone.
- **Focus ring on icon-only buttons** (back and refresh), in the theme: 3 dp lime. Before, with Tab, the back button showed no visible change and the refresh button barely got lighter.

Reviewed with no changes: orientation is not locked (`Info.plist` with portrait and landscape; Android without `screenOrientation`; `manifest.json` without `orientation`). Icon buttons have an accessible name, 48 dp targets, and images and watermarks in `ExcludeSemantics`. The grid, the `SafeArea`, the card with focus and Enter/Space, and sprites decoded at their size were already there.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes. App 218 (before 197), client 71, cache 33, repository 53: 375 |
| Layout tests | Stacked at 599 dp; side by side at 600×900 and 844×390; centered at 1440 (hero at x = 160, sheet up to 1280); skeleton by width |
| Text at 200 % | No overflows while loading and with data (with notice) at 390×844, 600×900, 844×390 and 1440×900, scrolling to the end |
| Scroll when crossing widths | 390 → 844 → 1200 → 390 keeps the offset. Without the `PageStorageKey`, the test fails (200 versus 0) |
| Flutter guidelines | `androidTapTargetGuideline`, `iOSTapTargetGuideline` and `labeledTapTargetGuideline` pass on the list and on the detail (stacked and side by side). Without the back button tooltip, it fails |
| Scrollbar | Desktop test: painted, #8E8DAB, 6 dp, does not fade. Without `thumbVisibility`, it fails |
| Focus | Tab to the back button shows the ring. It is kept when going from loading to data. List → detail → list walk-through with the keyboard only, with the real router |
| Headless Chrome, release, real API, 1440×900 | Tab reaches the cards with a lime ring; Enter and Space open the detail; Tab + Enter goes back. Going back with Tab + Enter: see the open risk in "What was not verified". Hover: border and tint. Scrollbar visible at rest |
| Detail in Chrome | 390, 599, 600, 839, 840, 1120, 1440, 1920 and 844×390. At 900×500 and 1440×500, after scrolling at 390, it stays scrolled |
| Mobile web (**emulation**, not a phone) | Headless Chrome with a Pixel 7 touch viewport (412×915, DPR 2.625), Android user agent and `navigator.platform` "Linux armv8l". No scrollbar; refresh (48×48) requests page 0 and shows the spinner; tapping a card opens the detail; going back with the app button and with the browser back; in landscape (915×412), 5 columns and side-by-side detail |
| Contrast (own WCAG calculation over `tokens.json`, not an external tool) | Primary text on background 17.85:1; secondary 8.70:1 (7.46 on surface2); tertiary on surface2 5.24; type pills from 4.58 (Dragon, white text) to 13.72. All 18 match what is declared |

Screenshots in `build/qa/` (ignored by git).

### Fixes during the PR review

- Explicit primary scroll in both layouts: PageDown and PageUp let you scroll the detail with focus on back, on desktop too.
- Back stays mounted across loading, data and error, and on resize. The width-change and failed-load tests reproduced the focus loss before the fix.
- Rotating during a gesture no longer restores zero: the mounted scroll is kept. The test reproduces a 200 dp offset during a drag and crosses the breakpoint before releasing.
- The skeleton test now checks the relative position of the hero and the sheet, besides the absence of exceptions.

These automated checks do not replace the manual QA pending in the next section.

## What was not verified (Martín's manual QA)

1. **Contrast with an external tool** (for example WebAIM Contrast Checker): #F4F3FF on #0B0B12, #ABAAC8 on #0B0B12 and #FFFFFF on #7458FF (Dragon, the lowest pair).
2. **Mobile web on a real Android** (Chrome): list, refresh with the button, detail, back with the button and with the system gesture, and landscape. Also, that the browser bars, when they appear or hide during scroll, do not cover anything (emulation does not reproduce it).
3. **TalkBack and VoiceOver:** a card ("Bulbasaur, number 1"), the "Back to Pokédex" button, the whole detail; that the artwork, the giant number and the watermarks are not read.
4. **Landscape on native iOS and Android:** side-by-side detail, notch and bars, and rotating with the detail scrolled.
5. **Text at the system's 200 %** on a device, in portrait and landscape.
6. **Saved data notice in landscape** with real data (offline or stale): above the sheet.
7. **Real mouse:** that the scrollbar widens to 10 dp on hover.

**Open risk:** in headless Chrome, going back with Tab + Enter failed in 2 of 22 runs, before the review fixes. Both were in the same run and the cause was not found; the next 19 runs went back. With the fixes applied it was repeated: 13 of 13 went back (8 opening with the keyboard, 5 with the mouse). The cause of those two is still unknown; it is worth repeating in the manual keyboard QA.

## Out of this delivery

- Animations (delivery 5), README and full QA (delivery 6). Desktop variant A (D10).
- The `packages/` structure, unchanged.

## Actual effort

| Type | Time |
|---|---|
| Automatic agent execution | Start: 2026-11-30 22:21:42 -03 (`date`, when creating the branch). End: 22:57:22 -03 (`date`, after `make check` and this note) |
| Human work (direction and review) | To be filled in by Martín |
| Waiting | Four web builds of about 25 s each and the Chrome runs, included in the time above |
