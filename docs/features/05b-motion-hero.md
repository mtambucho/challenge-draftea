# Delivery 5b — A1: the Pokémon comes out of the Poké Ball

**Branch:** `feat/motion-hero` · **Spec:** F7 (A1), F2 (navigation), section 6 (Parallel work) · **Design:** `V2_Motion` (row "Card → detail hero"), `tokens.json → motion` · **Decisions:** D13, D29, D32, D33.

This is the last part of delivery 5. It branches from `main` with deliveries 4 and 5a already merged.

## History of the delivery

1. **Sprite hero.** The first version did what A1 asked: the card sprite flew to the artwork's place. It had its PR (#9) and an independent review, with all fixes applied. Martín later added a fix of his own (`00bb960`): `HeroMode` did not stop a flight already in progress if "reduce motion" was turned on in the middle of the transition. That fix became moot with step 3, which removes the `Hero`. The Poké Ball covers the equivalent case: if "reduce motion" is turned on halfway through the opening, it jumps to the end, with a test.
2. **Test on the web.** Martín saw two problems. The sprite landed and, while the artwork came down, a dark square appeared. Also, the jump from pixel art to the official drawing looked bad; since D13 rules out the cross-fade, there was no way to smooth it.
3. **Scope change (D32).** Martín decided to replace the `Hero` with the Pokémon coming out of the Poké Ball, as in the games, and supplied the Poké Ball PNG. A version with smoke was tried first. Following his references, the final version replaces it with the opening in two halves with light. Before the code, the spec (A1) and the decisions were updated.

Two things remain from the `Hero`: the geometry shared between the skeleton and the loaded hero (D33), which now keeps the Poké Ball still, and the global key of the artwork frame. The `PokemonHero` component, the sprite wrapper in the card and the fixed duration of page transitions (the old D32) were reverted.

## What was done

- **`PokeballReveal`** (`design_system/components/`):
  - **While waiting:** the Poké Ball sways horizontally (`AppMotion.pokeballWobble`, 1.4 s, with a pause).
  - **When the child arrives,** in `AppMotion.pokeballOpen` (1 s):
    - the two halves, cut along the image strip, separate and fade out;
    - a flash comes out with 8 orbs of light moving away from the center;
    - the child grows from the center: first as a white silhouette, a tinted copy that fades out;
    - a ring expands and three star flashes close the animation.
  - Only position, scale and opacity are animated: nothing rotates.
  - With "reduce motion", the Poké Ball stays still and the child appears at once, without light. If "reduce motion" is turned on halfway through the opening, it jumps to the end.
- **`PokemonDetailArtwork`:** the artwork frame, in the skeleton and in the loaded hero.
  - It resolves the image on its own (with `CachedNetworkImageProvider` and the app cache; on mobile it is decoded at the displayed size) and gives `PokeballReveal` the artwork when it is ready.
  - If there is no artwork or the download fails, it passes "Artwork unavailable", which comes out without a silhouette.
  - It carries a `GlobalObjectKey` per page: it is the same element in loading and loaded, stacked and side by side. This way the Poké Ball does not restart when the data arrives or when the width changes.
- **Hero skeleton (D33):** same geometry as the loaded hero. In the 276 dp frame there is the Poké Ball, not the skeleton block.
- **Asset:** `assets/images/pokeball.png`, reduced from 1044 × 1280 to 384 × 471 px (85 KB). Its aspect ratio is in `PokeballReveal.assetAspectRatio`, so the Poké Ball takes its place before the image loads.
- **Unchanged:** the card does not animate when tapped and page transitions use each platform's duration.

## Tests

- **Component (7):** the sway moves only horizontally; the opening (the halves separate, there is light, the child grows and ends at scale and opacity 1); the silhouette that fades out; a placeholder without a silhouette; the opening when the child is there from the start; "reduce motion" still and instant; "reduce motion" halfway through the opening.
- **Detail (6, in place of the 2 for the artwork):** the URL goes through the image cache and is decoded at the size; the Poké Ball waits while the artwork downloads; the Pokémon comes out when the artwork is ready; it releases its copy of the image like a regular `Image`; a failed download shows the placeholder; the Poké Ball waits while the detail loads. Images are replaced in the tests by `PokemonDetailArtwork.imageFor`: one that never finishes, one that fails and a 1 × 1 PNG.
- **Navigation (3):** in both layouts, the Poké Ball waits in the frame and opens in the same place and with the same state when the data arrives; it keeps waiting when the width changes.
- **Reverted to `main`:** the duration test of `ReducedMotionPageTransitionsBuilder` and the `Hero` navigation tests.
- **Shimmer and sway:** both are infinite, so no test calls `pumpAndSettle` while a skeleton or the waiting Poké Ball is visible. The existing tests did not hang.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: format unchanged, analysis with no findings; app 262, client 71, cache 33, repository 53 |
| Mutation: without the frame's `GlobalKey` | The three "same Poké Ball" tests fail (two layouts and width change) |
| Frames rendered in a temporary test (deleted), every 70 to 100 ms | Opening, orbs, white silhouette, colors with ring and stars; it helped tune the light intensity and the layer order |
| Web, by Martín (`make run-web` and then `--profile`) | He saw the `Hero` and asked for the change. With the Poké Ball in profile mode: "así anda muy bien la velocidad" |

## What was not verified

- Real iOS, Android and screen reader.
- The animation with "reduce motion" in a real browser (it is covered by tests).

## Out of this delivery

- The rest of `V2_Motion` "Card → detail hero" (the gradient that grows from the card and the number that slides in) and the sheet rise.
- **List image:** Martín asked about a less pixelated image. There is no intermediate version in the sprites repository. The artwork and HOME weigh between 80 and 145 KB per image, against 0.6 to 3 KB for the sprite, and on Web they cannot be decoded smaller. The sprite is kept, which is the design's style.

## Second PR review

An independent, read-only agent reviewed PR #9 again with `pr-review`, now with the Poké Ball. It found nothing blocking. Fixed on the same branch:

- **Important, memory leak:** the `ImageStream` listener gets its own copy of the image and did not release it. Now it releases it. A test compares the open copies with those of a regular `Image`: without the fix, one extra remains.
- **Minor, hand-written curve:** the sway used `Curves.easeInOut`. Now it takes it from `AppMotion.pokeballWobbleCurve`.
- **Minor, performance:** the animations derived for the halves and the silhouette were created on every frame; now they are created once. Also, `PokeballReveal` has its own `RepaintBoundary`, so the infinite sway does not repaint the detail around it.
- **Minor, frame key:** it was `GlobalObjectKey(cubit)` and is now a `GlobalKey` owned by the view's `State`.
- **Minor, global state in tests:** `PokemonDetailArtwork.imageFor` is restored after every test in the file, not only in the artwork group. The frame state became private again and an unused `@visibleForTesting` field was removed.
- **Minor, leftovers:** `Hero` comments in the skeleton, an unused stub, a test that only verified the absence of `Hero` and an assertion that did not discriminate. D13 and the spec's exclusions no longer mention the sprite cross-fade.

**To decide (Martín):** the 1 s opening also runs when the artwork is already cached. Today it is documented as a cost in D32; it could be shown directly in that case.

The merge of the branch brings a merge commit that does not follow Conventional Commits: it is resolved by merging the PR with squash.

## Actual effort

| Type | Time |
|---|---|
| Automatic agent execution | Hero, PR and review: from 08:13 to 08:58 (`date`, 2026-12-01). Sprite fix and Poké Ball, with docs: from about 09:00 (no `date` at the start) to 09:39:31 -03 (`date`). Second review and fixes: until 09:51:11 -03 (`date`). The reading and the proposal of 2026-11-30 were not measured |
| Human work (direction and review) | To be filled in by Martín: includes the review on the web and the animation references |
| Waiting | Web builds (about 25 s each), screenshots and Martín's replies |
