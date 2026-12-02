# Pokédex — Draftea technical challenge

## What it is

A Flutter Pokédex (iOS, Android and Web) against PokéAPI: paginated list, detail, and visited data available offline. It is a selection challenge with a maximum of one day of effective development: requirements, tests and documentation first; polish with the time left.

- What is built: [docs/spec.md](docs/spec.md). **It is the contract.** If it differs from `design/`, the spec wins.
- Why: [docs/decisions.md](docs/decisions.md).
- Design: [design/README.md](design/README.md) and [design/tokens.json](design/tokens.json).

## Working rule

**Nothing is committed without Martín's approval, and nothing reaches `main` without him doing the merge.** The full flow is in the `sdd` skill. Never `git push` to `main` or `gh pr merge`.

Code, commits and documentation in English. UI text in English. Commits without a co-author line.

## Stack

- Flutter pinned with FVM (`.fvmrc`): every command goes with `fvm flutter` or `fvm dart`.
- Material is imported from `package:material_ui/material_ui.dart`, not from `package:flutter/material.dart`.
- State: `flutter_bloc`, Cubit only. Navigation: `go_router` without code generation.
- Network: `dio`. Persistence: `sembast` (`sembast_web` in the browser). Images: `cached_network_image`, the official artwork in the list and the detail.
- No code generation, except localizations (`gen-l10n`).

## Structure and layers

```
lib/
  app/              startup, router, injection
  failure/          failure types and classifier · view/ (how they look)
  images/           where Pokémon images come from, per platform
  navigation/       route names
  design_system/    tokens, theme and reusable components
  l10n/             texts (ARB)
  pokedex/          cubit/ · view/     (list)
  pokemon_detail/   cubit/ · view/
  data/
    api/            HTTP and response validation
    cache/          local storage (mobile and Web)
    repository/     domain models, cache against network, TTL
```

Dependencies go one way: view → Cubit → repository → clients.

- A view does not call the repository or the clients; a Cubit does not know `dio` or `sembast`.
- `main` is the only place in `lib/` that creates the clients.
- Code in `lib/data/` does not import Flutter.
- The repository throws only its own errors; the Cubit turns them into states.
- `design_system/` does not import any feature.
- Nothing outside `app/` and `main` imports `app/`: features and shared modules do not know the composition.
- A Cubit imports `failure/failure.dart`; only views import `failure/failure_view.dart`.

## Conventions

**Cubit**

- Immutable states with `Equatable`; `sealed class` when each state carries different data.
- Page/View: the Page provides the Cubit and the View consumes it.
- **Exception:** the list Cubit is created once above the router, so the list keeps its items when navigating. Its Page consumes that instance; it does not create another.
- Cubits emit states, never texts.
- Ephemeral UI state (scroll, focus, hover, animations) stays in the widget.

**Tests**

- `group` per class and per method; the test name describes the behavior.
- Mocks with `mocktail`, private to the file (`_MockX`). Cubits with `blocTest`.
- Parsers against fixtures taken from real responses.
- Widgets with the `pumpApp` helper and mocked Cubits.

## Commands

- `make check` — format, analysis and all VM tests under `test/`. It must pass before proposing a commit.
- `make test-web` — persistence tests against real IndexedDB in Chrome.
- `make build-web` — compile the Web release, including the Web cache path.
- `make serve-web` — build the Web release and serve it at `http://localhost:8080`: the app as a user gets it.
- `make run-web` / `make run` — the debug app in Chrome or on the connected device.
- `make l10n` — regenerates the localizations from the ARB.

## Skills

- `sdd` — the flow of each delivery and its approval gates.
- `crear-feature` — checklist for any screen or widget.
- `pokeapi` — what was verified about the API; read before touching the data layer.
- `pr-review` — checklist for reviewing a PR against the spec.
