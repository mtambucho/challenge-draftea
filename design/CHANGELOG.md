# Design changelog

## 2026-11-30 — v2 update: network-aware states, web refresh, accessibility

1. **Three failure cases**, each with its own icon and colour:
   - **Offline:** only when the OS reports no network. cloud_off, sky.
   - **No response:** a network is present but the server did not answer. dns icon, amber. Copy: "Can't reach the server" / "Check your connection and try again." + Retry. New frames `V2_S_List_NoResponse` and `V2_S_Detail_NoResponse`.
   - **Server error:** unchanged. warning icon, coral.
2. **Load-more footer:** "Couldn't load more" with three bodies: "You're offline." / "Can't reach the server." / "The next page didn't make it." Each uses its case's icon and colour (`V2_S_List_ErrorNext_Offline`, `_NoResponse`, `V2_S_List_ErrorNext`).
3. **Saved-data banner,** two variants:
   - "Offline — showing saved data": amber.
   - "Showing saved data — couldn't update": surface3 background with a sync_problem icon.
   - Where it appears: the list, the phone detail, the landscape detail (top of the sheet), the desktop A detail pane (top-right of the hero) and the desktop B detail page (top bar, right).
4. **Refresh-failed snackbar** (new): floats 24 dp above the bottom, with a surface3 background, body text and the case's icon.
   - Copy: "Couldn't refresh: you're offline." / "…: can't reach the server." / "…: the server returned an error."
   - It is non-blocking and the list stays visible.
5. **Web refresh button** (new): a 48 dp circular icon button (surface2, refresh icon) to the right of the "Pokédex" title.
   - Where: on web at phone width (`V2_List_Web`), in desktop A (replaces the "Refresh" pill) and in desktop B (replaces the pill).
   - Refreshing state: the button is disabled and shows a small lime spinner (`V2_List_WebRefreshing`, `V2_DeskA_Refreshing`, `V2_DeskB_Refreshing`).
   - Mobile keeps pull-to-refresh.
6. **Empty state:** "This patch of grass is empty. Refresh to check again."
7. **Reduce motion:** every animation becomes an instant change. The "150 ms fade" option is gone (`V2_Motion`, `tokens.json → motion.reducedMotion`).
8. **Large text (> 1.5):** the list uses 1 column under 600 dp, 2 columns from 600 to 839 dp and 3 columns from 840 dp (`tokens.json → breakpoints.textScale`, `V2_TextScale` note).
9. **Card min-height 212:** the card height is now a minimum, not a fixed value. Example at 4 columns, 720 dp wide: `V2_Card4Col`, with 24 dp of clearance between the sprite and "#025" + name.

No colour, font or spacing token changed.
