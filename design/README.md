# Pokédex — UI design (v2, dark)

This is the original design reference, not a description of every detail in the delivered app. Some choices changed during implementation, including list artwork and the desktop navigation layout. For the current behavior, see [the specification](../docs/spec.md), which takes precedence over this reference.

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
- Refresh:
  - Mobile keeps pull-to-refresh.
  - On web (phone width and both desktop variants), a 48 dp circular icon button (surface2, refresh icon) sits to the right of the "Pokédex" title.
  - While refreshing, the button is disabled and shows a small lime spinner.
- Cards keep a minimum height of 212, never a fixed one. At 4 columns (600–839 dp) the 2× sprite therefore never overlaps "#025" or the name. Lay out sprite and label in a Column with `ConstrainedBox(minHeight: 212)`, not a Stack.

| Frame | Source |
|---|---|
| Phone list (header expanded) | `V2_List.dc.html` |
| Phone list (header collapsed) | `V2_List_Collapsed.dc.html` |
| Card component (states: default, hover, focus, selected, pressed) | `V2_Card.dc.html` |
| Landscape 844×390 (4 cols, 48 dp cutout inset) | `V2_ListLandscape.dc.html` |
| Web at phone width, refresh button idle / refreshing | `V2_List_Web.dc.html`, `V2_List_WebRefreshing.dc.html` |
| Medium 600–839: card at 4 columns, min-height 212 | `V2_Card4Col.dc.html` |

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
| A: grid pane (640, 3 cols) + detail pane with hero, refresh icon button | `V2_DeskA.dc.html` |
| A: refreshing (button disabled, lime spinner) | `V2_DeskA_Refreshing.dc.html` |
| A: no selection | `V2_DeskA_Empty.dc.html` |
| B: wide grid (max 1280, 6 cols), refresh icon button | `V2_DeskB.dc.html` |
| B: refreshing (button disabled, lime spinner) | `V2_DeskB_Refreshing.dc.html` |
| B: centered detail page (max 1120) | `V2_DeskBDetail.dc.html` |
| Card states (hover lift, focus ring, selected, pressed) | `V2_WebStates.dc.html` |

Card states on web:

- **Hover:** translateY −4, tint 40 %, tint stroke.
- **Focus:** keyboard only, 3 dp lime ring with 3 dp offset.
- **Selected:** 2 dp lime stroke plus a check badge.
- **Scrollbar:** always visible.

## States

Every empty or error state uses an icon in coloured rings, a title in display type, toned copy and a lime "Retry" pill (52 dp).

The app tells three failure cases apart, and each has its own icon and colour so they never look alike:

| Case | When | Icon · colour |
|---|---|---|
| Offline | Only when the OS reports no network at all | cloud_off · sky #45B5FF |
| No response | A network is present but the server did not answer (timeout, DNS, connection refused) | dns · amber #FFB23E |
| Server error | The server answered with an error | warning · coral #FF6B57 |

| State | Copy | Source |
|---|---|---|
| List loading | shimmer skeleton cards | `V2_S_List_Loading` |
| List server error | "Our Pokédex took a tumble" / "Something broke on our side. Give it another go." | `V2_S_List_Error` |
| List offline, nothing saved | "No signal in the tall grass" / "You're offline and nothing is saved yet. Connect and we'll fetch your Pokédex." | `V2_S_List_Offline` |
| List no response | "Can't reach the server" / "Check your connection and try again." | `V2_S_List_NoResponse` |
| List empty | "No Pokémon found" / "This patch of grass is empty. Refresh to check again." | `V2_S_List_Empty` |
| Loading more | lime spinner + "Loading more…" at the bottom | `V2_S_List_LoadingNext` |
| Load-more error, offline | "Couldn't load more" / "You're offline." | `V2_S_List_ErrorNext_Offline` |
| Load-more error, no response | "Couldn't load more" / "Can't reach the server." | `V2_S_List_ErrorNext_NoResponse` |
| Load-more error, server | "Couldn't load more" / "The next page didn't make it." | `V2_S_List_ErrorNext` |
| Saved data, no network | thin amber banner "Offline — showing saved data" | `V2_S_List_OfflineBanner` |
| Saved data, any other failure | thin banner "Showing saved data — couldn't update" (sync_problem icon) | `V2_S_List_StaleBanner` |
| Refresh failed, offline | floating snackbar "Couldn't refresh: you're offline." | `V2_S_List_RefreshFailed_Offline` |
| Refresh failed, no response | floating snackbar "Couldn't refresh: can't reach the server." | `V2_S_List_RefreshFailed_NoResponse` |
| Refresh failed, server | floating snackbar "Couldn't refresh: the server returned an error." | `V2_S_List_RefreshFailed_Server` |
| Detail loading | shimmer hero + sheet | `V2_S_Detail_Loading` |
| Detail server error | "This one got away" | `V2_S_Detail_Error` |
| Detail offline, not saved | "Not in your saved Pokédex" | `V2_S_Detail_Offline` |
| Detail no response | "Can't reach the server" / "Check your connection and try again." | `V2_S_Detail_NoResponse` |
| Detail saved data, no network | banner "Offline — showing saved data" | `V2_S_Detail_OfflineBanner` |
| Detail saved data, other failure | banner "Showing saved data — couldn't update" | `V2_S_Detail_StaleBanner` |
| Detail banners, landscape (top of the sheet) | both variants | `V2_DetailLandscape_OfflineBanner`, `V2_DetailLandscape_StaleBanner` |
| Detail banners, desktop A (top-right of the hero) | both variants | `V2_DeskA_OfflineBanner`, `V2_DeskA_StaleBanner` |
| Detail banners, desktop B (top bar, right) | both variants | `V2_DeskBDetail_OfflineBanner`, `V2_DeskBDetail_StaleBanner` |
| Artwork missing | hide_image icon in a dashed ring + "Artwork unavailable" | `V2_S_Detail_ImageError` |

Notes on the banners and the refresh notice:

- **Load-more errors** keep every item already loaded.
- **Saved-data banners** are thin, persistent and non-blocking.
- **Refresh-failed snackbar:** floats 24 dp above the bottom, with a surface3 #272739 background, body text and the case's icon. It is non-blocking and the list stays visible.

## Motion

Full spec in `V2_Motion.dc.html` and in `tokens.json → motion`. Animate transform and opacity only.

- **Hero transition:** `Hero(tag: 'mon-<id>')`, 420 ms easeOutCubic. The sprite cross-fades into the artwork mid-flight.
- **Sheet rise:** 320 ms, starting 80 ms after the hero flight. Stat bars then fill in 600 ms, staggered 40 ms, with the values counting up.
- **Skeleton shimmer:** one shared 1.4 s controller, white 7 % band at 105°.
- **Card press:** scale 0.97, spring release. Hover: lift over 160 ms.
- **Header collapse:** scroll-linked.
- **Reduce motion** (`MediaQuery.disableAnimations`), **not implemented**. The design asks that every animation becomes an instant change: There is no hero flight, no tweens and no shimmer sweep, and the bars are drawn at their final value.

## Accessibility

- All text is AA. The type pills use dark text, except Dragon, which uses white (4.6:1).
- Touch targets are at least 48×48.
- Text scale above 1.5:
  - The list grid uses 1 column under 600 dp, 2 columns from 600 to 839 dp and 3 columns from 840 dp.
  - Detail stats stack.
  - Display sizes use non-linear scaling (40 → 56).
- The watermark and the hero numbers are decorative (`ExcludeSemantics`).
