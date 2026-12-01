# Fixes from the architecture review

**Branch:** `fix/review-hardening` · **Spec:** F2 and F3, no scope change.

They come from a full code review done on 2026-12-01, with the criteria of a demanding evaluator. Two findings are fixed here; the rest stays as pending.

## What was done

- **Unexpected errors (D34):** the list and detail Cubits also catch anything that is not a `PokemonRepositoryException`. They emit the error state with "Retry" and report it with `addError`. `AppBlocObserver` (`lib/app/`) logs it; `main` installs it.
- **Less strict detail parser (D35):** it accepts empty abilities and no longer rejects repeated slots (a repeated type is shown once) or artwork URLs without `http`. Without abilities, the detail does not show that section.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes. App 272 (before 267, with PR #10 already integrated), client 71, cache 33, repository 53: 429 |
| New tests | Unexpected error on the first load, on the next page, on refresh and on the detail (error state and `addError`); detail without abilities in the parser and in the view; repeated type and unvalidated artwork URL in the parser |
| Removed tests | Three parser rejections (empty abilities, repeated slot, invalid URL) |

## What was not verified

- It was not checked against the API whether any Pokémon without abilities exists: the change is preventive.
- It was not tried on a device or in the browser: nothing visible changes except the case without abilities.

## Repository write ordering

In this delivery's PR the write ordering (`_lastRequest`, `_lastStore`) was removed and then reverted, because it reopened two races that the spec did not declare. It was taken up again in a separate PR (`refactor/drop-write-ordering`), this time with the spec change: F3 declares it as a limitation and D36 explains why it is accepted. Tests: repository 51 (before 53).

## Out of this delivery

- Show the saved data instantly when it is stale and refresh behind it (pending item 3, D3): it changes the repository contract and the spec.
- Cancel the HTTP request when the repository timeout expires.
- CI and an end-to-end integration test.

## Actual effort

| Type | Time |
|---|---|
| Automatic agent execution | 2026-12-01, from 10:46 to 10:55 and again until 11:03 -03 for the second review (end from the commit times; its start was not recorded), including the fixes from the two PR reviews and six runs of `make check` |
| Human work (direction and review) | To be filled in by Martín |
