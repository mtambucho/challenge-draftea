---
name: pr-review
description: Checklist for reviewing a Pokédex PR against the spec, the architecture and the project conventions.
when_to_use: Use when reviewing a PR or a branch before the merge. The review is read-only: it reports findings, it does not modify files.
---

# PR review

The reviewer did not write the code and does not assume it works. Each finding cites file and line, and says which concrete input produces which incorrect result.

## 1. Scope

- [ ] The change matches the current specification and has a coherent scope.
- [ ] Each acceptance criterion of the feature is covered by a test or by a reported manual step.
- [ ] It does not add functionality the spec does not ask for.
- [ ] If the scope changed, the spec and `decisions.md` are updated in the same PR.

## 2. Layers

- [ ] No view imports the repository, `dio`, `sembast` or `lib/data/api/` or `lib/data/cache/`.
- [ ] No Cubit imports `dio`, `sembast` or `lib/data/api/` or `lib/data/cache/`.
- [ ] Only `main` (or the app startup) creates the clients.
- [ ] Code in `lib/data/` does not import Flutter.
- [ ] The repository throws only its own errors.
- [ ] `design_system/` does not import any feature.
- [ ] Nothing outside `lib/app/` and `main` imports `lib/app/`; no Cubit imports `failure/failure_view.dart`.

The compiler does not enforce this boundary: it is reviewed here.

## 3. Behavior that tends to fail

- [ ] Pagination: the offset advances only after a success; retry uses the same offset; there are no duplicates.
- [ ] Refresh: it invalidates in-flight loads; if it fails, it keeps what is visible.
- [ ] Cache: an invalid response does not overwrite valid data; a write failure does not prevent showing the remote data; a 404 wins over saved data.
- [ ] The end of the list comes from `next == null`, never from a page missing in the cache.
- [ ] "Offline" appears only when, after a no-response failure, the system reports that there is no network at all; with network, "Can't reach the server".
- [ ] There is a single instance of the list Cubit, created above the router; its Page does not create another.
- [ ] "Not found" offers no retry; recoverable errors do.
- [ ] The id comes from the item's `url`, not from its position.
- [ ] There is no detail request per list item.

## 4. Interface

- [ ] No colors, text sizes, spacing or durations written in the screens.
- [ ] No fixed texts outside the ARB.
- [ ] Layout by width, not by orientation.
- [ ] What is tapped receives focus and activates with the keyboard; images with a label or marked as decorative.
- [ ] Lazy lists; no blur.

## 5. Tests

- [ ] The tests would fail if the behavior broke (not just "it renders").
- [ ] Mocks private to the file; no shared state between tests.
- [ ] Parsers tested with fixtures, including null optional fields and an invalid response.

## 6. Documentation and commits

- [ ] The change and its validation are described accurately.
- [ ] Atomic commits, in English, in Conventional Commits and without a co-author line.
- [ ] No secrets, unnecessary generated files or changes unrelated to the delivery.

## Report

A list ordered from most to least severe. For each finding:

- **Where:** file and line.
- **What happens:** concrete input or situation and incorrect result.
- **Severity:** blocks the merge, should be fixed, or minor.

If there are no findings, say so, and state what was reviewed and what could not be checked.
