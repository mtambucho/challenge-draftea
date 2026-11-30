# Pokédex — UI design (v2, dark)

Live canvas (all frames, interactive): https://claude.ai/artifact/SU6NKDfGEms1qMeJfEu4zR — page **"v2 — Redesign (dark)"**.
Page "v1 — Material baseline" is the earlier, discarded direction.

- `tokens.json` — colours (background, surfaces, list palette, 18 types), fonts, type scale, spacing, radii, breakpoints, component sizes, motion.
- `source/` — the source of every v2 frame (`.dc.html`, HTML + inline styles). Open them as reference for exact values. They render only inside the canvas.

All UI copy is English. Images in the frames are placeholders (a pixel egg for sprites and a vector egg for the artwork). Swap in the real PokéAPI sprites and artwork.

## Visual direction

- Dark theme first: background `#0B0B12`, surfaces `#14141F` / `#1C1C2A` / `#272739`, a single lime accent `#C6F432` (actions, focus, selection).
- Space Grotesk for names, numbers and buttons, with tabular figures. Inter for copy and labels.
- Generous radii: cards 24, sheet 32, pills 18. No blur, no glass, no large diffuse shadows. Only simple linear and radial gradients.

## List

- Data per item: number, name and a 96 px sprite. Nothing else.
- Phone: 2-column grid of 173×212 cards.
- Each card has:
  - the number as a huge watermark (`025`, tint @ 20 %),
  - the sprite at 2× with `FilterQuality.none`,
  - `#025` in the tint colour,
  - the name in display type.
- Tint = `palette[(n-1) % 6]`, giving a tint gradient 26 % → surface.
- Large "Pokédex" header (48 pt, "NATIONAL INDEX" badge) that collapses to a 64 dp bar on scroll.

| Frame | Source |
|---|---|
| Phone list (header expanded) | `V2_List.dc.html` |
| Phone list (header collapsed) | `V2_List_Collapsed.dc.html` |
| Card component (states: default, hover, focus, selected, pressed) | `V2_Card.dc.html` |
| Landscape 844×390 (4 cols, 48 dp cutout inset) | `V2_ListLandscape.dc.html` |

## Detail

- Full-bleed hero with a gradient of the primary type colour and the giant number at 16 %.
- The artwork overlaps the top edge of a rounded sheet (radius 32) that rises 32 dp over the hero.
- The sheet contains:
  - name and type pills,
  - two big data cards (height, weight),
  - 6 stat bars (12 dp, type colour, value 20 pt, total),
  - abilities as rows with a "Hidden" badge.

| Frame | Source |
|---|---|
| Phone detail (full scroll; dashed line = 844 fold) | `V2_Detail.dc.html` |
| Landscape: hero left, sheet scrolls right | `V2_DetailLandscape.dc.html` |
| Text scale 200 % | `V2_TextScale.dc.html` |

## Desktop / web 1440×900

| Variant | Source |
|---|---|
| A: grid pane (640, 3 cols) + detail pane with hero | `V2_DeskA.dc.html` |
| A: no selection | `V2_DeskA_Empty.dc.html` |
| B: wide grid (max 1280, 6 cols) | `V2_DeskB.dc.html` |
| B: centered detail page (max 1120) | `V2_DeskBDetail.dc.html` |
| Card states (hover lift, focus ring, selected, pressed) | `V2_WebStates.dc.html` |

Card states on web:

- **Hover:** translateY −4, tint 40 %, tint stroke.
- **Focus:** keyboard only, 3 dp lime ring with 3 dp offset.
- **Selected:** 2 dp lime stroke plus a check badge.
- **Scrollbar:** always visible.

## States

Every empty or error state uses an icon in coloured rings, a title in display type, toned copy and a lime "Retry" pill (52 dp).

| State | Copy | Source |
|---|---|---|
| List loading | shimmer skeleton cards | `V2_S_List_Loading` |
| List error | "Our Pokédex took a tumble" | `V2_S_List_Error` |
| List offline, nothing saved | "No signal in the tall grass" | `V2_S_List_Offline` |
| List empty | "No Pokémon found" | `V2_S_List_Empty` |
| Loading more | lime spinner + "Loading more…" at the bottom | `V2_S_List_LoadingNext` |
| Load-more error | inline card "Couldn't load more" + Retry, keeps loaded items | `V2_S_List_ErrorNext` |
| Offline with saved data | thin amber banner "Offline — showing saved data" | `V2_S_List_OfflineBanner` |
| Detail loading | shimmer hero + sheet | `V2_S_Detail_Loading` |
| Detail error | "This one got away" | `V2_S_Detail_Error` |
| Detail offline, not saved | "Not in your saved Pokédex" | `V2_S_Detail_Offline` |
| Artwork missing | hide_image icon in a dashed ring + "Artwork unavailable" | `V2_S_Detail_ImageError` |

## Motion

Full spec in `V2_Motion.dc.html` and in `tokens.json → motion`. Animate transform and opacity only.

- **Hero transition:** `Hero(tag: 'mon-<id>')`, 420 ms easeOutCubic. The sprite cross-fades into the artwork mid-flight.
- **Sheet rise:** 320 ms, starting 80 ms after the hero flight. Stat bars then fill in 600 ms, staggered 40 ms, with the values counting up.
- **Skeleton shimmer:** one shared 1.4 s controller, white 7 % band at 105°.
- **Card press:** scale 0.97, spring release. Hover: lift over 160 ms.
- **Header collapse:** scroll-linked.
- **Reduce motion:** everything becomes an instant change or a 150 ms fade.

## Accessibility

- All text is AA. The type pills use dark text, except Dragon, which uses white (4.6:1).
- Touch targets are at least 48×48.
- Text scale above 1.5: the grid drops to 1 column and the stats stack. Display sizes use non-linear scaling (40 → 56).
- The watermark and the hero numbers are decorative (`ExcludeSemantics`).
