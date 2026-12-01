---
name: crear-feature
description: Checklist for creating or changing any screen, widget or component of the Pokédex.
when_to_use: Use whenever something visible is created or changed: a screen, a card, a state, a design system component.
---

# Create a feature

Every item that is skipped is a defect, not a suggestion.

## 0. Before starting

1. Read the feature in [docs/spec.md](../../../docs/spec.md). The spec prevails over `design/`.
2. Open the matching frame in `design/source/` (the table in `design/README.md` says which one). It is the reference for layout and measurements.
3. Material is imported from `package:material_ui/material_ui.dart`.

## 1. Structure

```
lib/<feature>/
  <feature>.dart        barrel
  cubit/                <feature>_cubit.dart · <feature>_state.dart
  view/                 <feature>_page.dart · <feature>_view.dart · widgets/
```

- **Page:** provides the Cubit. No layout.
  - **Exception: the list.** Its Cubit is created once above the router (spec, F2), to keep the items when navigating. The list Page consumes that instance and never creates another with `BlocProvider(create: …)`.
- **View:** consumes the state and composes widgets.
- A widget that serves more than one screen goes to `lib/design_system/`.

## 2. Styles: from the design system

| Value | Where it comes from |
|---|---|
| Color | The theme: `Theme.of(context).colorScheme` or `context.palette` |
| Text | `Theme.of(context).textTheme`; in the widget only `copyWith(color: …)` |
| Spacing, radius | `AppSpacing`, `AppRadius` |
| Duration and curve | `AppMotion` |
| Breakpoint width | `AppBreakpoints` |
| A layout's own measurement (hero height, card ratio) | Named constant in the widget file |

If a token is missing, it is added to the design system, taken from `design/tokens.json`. The value is not written in the screen.

## 3. Texts

- Fixed texts go in `lib/l10n/arb/app_en.arb` and are read with `context.l10n`.
- Remote data (names, types, abilities) is shown with formatting and does not go to the ARB.
- A Cubit does not return texts: it emits a state or an error type and the view translates it.
- The app says "offline" only when, after a no-response failure, the system reports that there is no network at all; otherwise, "Can't reach the server" (spec, F3; D19).

## 4. States

Each view implements the states the spec defines for its feature, no more and no less. The usual ones:

- loading, with skeleton;
- **recoverable** error (no response, or an error or invalid response): the message that matches the failure type and a retry;
- **nonexistent** resource (404 on the detail): "not found" with a link to the list and **no** retry, because retrying does not change the result (spec, F2);
- empty, only where it applies: the list has it, the detail does not;
- data, and saved data that could not be refreshed (non-blocking notice).

When in doubt, the feature's state list in the spec rules.

Use the design system's state components.

## 5. Responsive

- The layout depends on the **available width** (`LayoutBuilder` or `MediaQuery.sizeOf`). Never on orientation.
- The columns and the detail layout are those in the F4 tables of the spec.
- All content scrolls; nothing has a fixed height that cuts text.
- `SafeArea` on the screen edges.

## 6. Accessibility

- Informative image with `semanticLabel`; decorative with `excludeFromSemantics: true`.
- Watermarks and giant numbers, inside `ExcludeSemantics`.
- Everything that is tapped is an `InkWell` or a button, never a bare `GestureDetector`: it must receive focus and activate with Enter or Space.
- Touch target of 48 × 48 dp at minimum.
- Icon-only buttons, with `tooltip`.
- Focus is always visible.
- Test with text at 200 %.

## 7. Performance

- Lists and grids with lazy constructors (`SliverGrid`, `builder`).
- `const` wherever possible.
- No blur, no large shadows.
- Images: on mobile they are decoded at the size they are shown; on Web that adjustment does not apply, so the list uses the SVG (D40) and the large artwork only as its fallback.
- An animation only changes position, scale or opacity. It does not check `MediaQuery.disableAnimationsOf(context)`: the app does not honor "reduce motion" (D45).

## 8. Tests

| If the feature… | Minimum test |
|---|---|
| adds or changes a Cubit | `blocTest` for each path: success, error, empty and the races the spec describes |
| adds a view with states | one widget test per state, and that retry calls the Cubit |
| changes the layout by width | number of columns or layout at each width |
| fixes a bug | a test that failed before the fix |

## 9. Before proposing the commit

- [ ] Any color, text size, spacing or duration written by hand in a screen?
- [ ] Any fixed text outside the ARB?
- [ ] Are the states the spec defines for this feature resolved?
- [ ] Can it be used with a keyboard and with a screen reader?
- [ ] Does it work at the four widths and with text at 200 %?
- [ ] Does `make check` pass?
