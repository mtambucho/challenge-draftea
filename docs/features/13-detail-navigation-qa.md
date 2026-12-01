# Delivery 13 — Mobile QA and detail navigation at 200 %

**Branch:** `fix/detail-navigation-qa` · **Spec:** F6, section 7 (manual QA) · **Decisions:** D42.

## What was done

- **Mobile QA** on the Android emulator and the iOS simulator, recorded in [qa-mobile.md](../qa-mobile.md) with passed, failed and not verified cases.
- **M01 fix:** with 200 % text, the back button covered the weight at the bottom of the stacked detail. `PokemonDetailLayout` now gives the back button and the saved-data notice a row of their own, outside the scroll viewport, when the system text is enlarged. At the default size the hero stays full bleed under the floating button, as in `V2_Detail` (D42).
- **Tests:**
  - scrolled text stays clear of the back button at 200 %;
  - a wrapped saved-data notice stays above the viewport at 200 %;
  - at the default size the hero starts at the top edge, with the button and the notice over it;
  - changing the text size keeps the scroll offset.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: app 336, client 77, cache 33, repository 62 |
| New tests | The two 200 % tests failed before the fix. The full-bleed test fails with a row reserved at every size (the hero starts at 72 dp) |
| Android emulator, 200 % | No intersection between the button and the scroll viewport; rotation and back keep the state (see the QA report) |

## What was left out

- The native retest ran on a first version that reserved the row at every text size. At 200 % the final layout is the same; the default size is covered by widget tests only.
- At the default size, content still passes under the floating button while scrolling, as designed.
- With enlarged text, the hero keeps its own clearance for the button, so the artwork is lower than strictly needed.
- The detail error state keeps the floating button over its scroll view; it was not checked at 200 % on a short screen.
- iOS offline, exact 200 % on iOS, full screen reader passes and physical devices are pending (see the QA report).

## Real effort

- Agent execution: the QA session was not timed; the first fix took 13:24–13:28 local, plus test and build waits; the review fixes were not timed separately.
- Human work: direction and review by Martín (to be completed).
