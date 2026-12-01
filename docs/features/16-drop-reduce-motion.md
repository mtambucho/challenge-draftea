# Delivery 16 — Drop "reduce motion"

**Branch:** `refactor/drop-reduce-motion` · **Origin:** requested by Martín on 2026-12-01, after the mobile QA · **Spec:** F6, section 5 · **Decisions:** D45 (replaces D31; changes D22, D32, D41 and D44).

## What was done

- **Why:** on an Android phone with "Transition animation scale" at 0 (a developer setting), Flutter reports "reduce motion", so the detail showed neither the Poké Ball nor the animated 3D model. The brief does not ask for "reduce motion", and the evaluator could miss the animations without knowing they exist (D45).
- **`AppMotion`** loses `reduced`, `resolve` and `animationStyle`; `ReducedMotionPageTransitionsBuilder` is deleted and the theme keeps Flutter's default page transitions.
- **Components:** the stat bars, the skeleton shimmer, the snack bar, the pressable card, the Poké Ball and the list header no longer check the setting. The header always scales and docks (the D31 path is gone).
- **Detail artwork:** in `PokemonArtworkCubit` the animated 3D model depends only on the network. Gone: `reducedMotionChanged`, the re-check of `_mayAnimate` after the download (so a network lost during a download that still succeeds now shows the animated model, not the still image), and swapping to the still image when the setting turns on (`_showStill`). The widget no longer passes the setting.
- **Tests:** the 28 tests that covered "reduce motion" or the removed code are removed: `test/design_system/app_motion_test.dart` (11), the components (8), the list header (1), the detail view (4) and the artwork Cubit (4). That file also held the only `NoticeSnackBar` tests: a new `notice_snack_bar_test.dart` keeps the one that is not about reduce motion (it fades in) and adds that it shows its message and icon.
- **Docs:** spec (F2, F6, section 5, exclusions, new intermediate delivery; the manual QA check for "reduce motion" is replaced by one that the animations still run), D45, D44, D41, D32, D31, D22, `docs/qa-mobile.md`, `design/README.md` and the `crear-feature` and `pokeapi` skills.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: app 375 (401 − 28 removed + 2 new), client 77, cache 33, repository 62 |
| `grep` for `reduced`, `reduce motion`, `disableAnimations`, `ReducedMotion` in `lib/` and `test/` | No matches |

## What was left out

- Not run on a device with this branch. The cause was confirmed beforehand on the Xiaomi (`transition_animation_scale = 0`, `animator_duration_scale = 1`) and the animated WebP loads and animates on the iOS simulator.
- The earlier delivery notes (00, 03b, 05a, 05b, 11, 12) and `design/CHANGELOG.md` keep their mentions of "reduce motion": they record what was done then.

## Real effort

- Agent execution: about 25 minutes (diagnosis before it not counted), plus about 10 minutes redoing it on top of `main` after PR #22 moved the artwork logic into a Cubit, plus `make check` runs.
- Human work: direction and review by Martín (to be completed).
