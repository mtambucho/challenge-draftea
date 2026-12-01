# Stale data at once, updated in the background

**Branch:** `feat/stale-while-revalidate` · **Spec:** F3 (policy table and rules), pending item 3 of section 9 · **Decision:** D39, and D3 updated.

## What was done

- **Repository:** `watchPage` and `watchPokemon` return streams and replace `fetchPage` and `fetchPokemon`. A fresh, missing or force-refreshed entry gives one result. A stale one gives the saved data at once, flagged `Fetched.isRevalidating`, and then the outcome of the network request: new data, the saved data flagged as stale, or the error. A `StreamController` drops results that arrive after the listener left, and the request still saves its response or deletes the entry on a 404.
- **Detail Cubit:** shows the saved detail at once, then replaces it, adds the saved-data notice, or goes to "not found" on a 404. Closing the screen cancels the subscription.
- **List Cubit:** a stale page is shown at once and the next page can be requested before its update arrives. A successful update replaces only that page's items, found from how many items each page added, without repeating ids. A failed update sets the notice. Refresh and close cancel pending updates.
- No view changed.

## How it was verified

| Check | Result |
|---|---|
| `make check` | Passes: app 296 (before 272), client 71, cache 33, repository 60 (before 51) |
| Repository tests | Stale entry with a valid response, no response, 500, 429 and invalid response; stale detail with 404; fresh, missing and force-refreshed entries give one result; the timeout applies to the background update; a late response after the listener left is still saved; a late 404 still deletes the entry without an unhandled error |
| Cubit tests | Detail: new data, notice, 404, saved data shown before the update, close during the update. List: stale first page and stale next page, `loadMore` before the update, only the page's segment replaced, a page kept in place when an earlier one changes size, no duplicates, failed updates, refresh and close cancel pending updates |
| Mutation check | Five deliberate bugs (no deduplication, `hasMore` always updated, no cancel on refresh, segment counted from the front, no generation check): each one makes a test fail |

## PR review

An independent review found no blocking bug; the segment replacement held up under probe tests with out-of-order updates and pages that shrink, grow or repeat ids. Fixed:

- A refresh that failed after cancelling the updates of stale pages left them on screen with no notice. Now they get the saved-data notice. Test added.
- An update that ended the list left a failed next page with "Retry". Now it clears it. Test added.
- F1 said there are never two page requests at the same time; it now excludes the background updates. Section 7 lists the new cases.
- Two tests did not reach the path their name describes; they now do.

Both new tests fail with the fixes reverted.

## What was not verified

- In a browser or on a device: there is no new UI, but the content of a page or a detail can now change a moment after it appears. Worth a look in the manual QA with a slow network.

## Out of this delivery

- An "updating" indicator: the design has none.
- Refreshing a detail, or a page after the first, on demand.

## Actual effort

| Kind | Time |
|---|---|
| Automated agent run | 2026-12-01, about 12 min for the code and tests (agent), and until 13:36 -03 (`date`) for the documentation |
| Human work (direction and review) | To be completed by Martín |
