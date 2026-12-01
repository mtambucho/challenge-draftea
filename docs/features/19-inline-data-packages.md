# Inline the local data packages

**Branch:** `refactor/inline-data-packages` · **Base:** `origin/main` at `130c01d`.

## What changed

- Moved the existing HTTP client and response models to `lib/data/api/`, persistence and its conditional file/IndexedDB implementations to `lib/data/cache/`, and domain models and cache policy to `lib/data/repository/`. No new layer or abstraction.
- Kept pagination, response validation, error translation, TTL, stale-while-revalidate, offline fallback and the 404 rule unchanged. Database name, stores, schema version, serialization and the Web platform selector are unchanged, so existing persisted data remains compatible.
- Moved all 10 data test files, both helpers and all eight JSON fixtures into `test/data/`. Adapted imports, fixture paths and the test runner to `flutter_test`.
- Reduced four package manifests to one and four analyzer configurations to one: six configuration files removed. Four test roots are now one. Removed per-package dependency, analysis and test loops and the obsolete lockfile ignore rule.
- Promoted the existing `dio`, `path`, `sembast` and `sembast_web` dependencies to the app manifest without changing resolved versions. Updated documentation and local architecture instructions; earlier delivery notes remain historical and link here.
- CI runs `make check`, `make test-web` (all cache tests in Chrome) and `make build-web` (release).

## Verification

| Check | Result |
|---|---|
| `make check` | Passed: format, analysis with fatal infos, 510 VM tests |
| `make test-web` | Passed: 31 browser tests, including three against real IndexedDB |
| `make build-web` | Passed: release JavaScript build and Wasm dry run; `build/web` generated |
| Migration comparison | All 18 implementation files match the base after excluding imports/exports, comments and whitespace; all test files and fixtures retained |
| Original worktree | Still clean on `docs/readme-and-qa` at `77d1767`; all migration changes are isolated in the new worktree |

## Pending manual validation

Repeat list → pagination → detail → offline relaunch on iOS and Android, including an upgrade with existing saved data. On Web, serve the release build and repeat offline reload with the service worker and an existing IndexedDB database. Safari, Firefox and mobile browsers remain unverified. The updated GitHub Actions workflow must be checked on the PR.

## Effort

Automated implementation and local verification on 2026-12-01. The Web release compiler reported 23.8 seconds; total agent and human time were not separately measured. Martín approved creating the commits and PR after reviewing the migration summary; code review remains pending.
