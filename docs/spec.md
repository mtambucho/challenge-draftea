# Pokédex specification

This describes the current delivery. The original requirements are in the challenge brief, which is not part of this repository; trade-offs are in [decisions.md](decisions.md).

## List

Fetch `GET /pokemon?limit=40&offset=n`. Show a lazy responsive grid with name, id and artwork derived from the id, without detail requests for each card. Show loading, empty and initial error states. Load subsequent pages near the end; preserve items and offer retry on failure. Advance the offset only on success, avoid duplicate ids and use the server's `next` value to determine the end. Refresh requests the first page, retains the list and invalidates older requests.

## Detail and navigation

Fetch `GET /pokemon/{id}/` and show name, id, types, dimensions, six base stats and abilities. Try the animated model, then official artwork, then a placeholder. Show loading, retryable error and not-found states. A detail URL opens directly; invalid ids and unknown routes show not found. Browser navigation and the app back action return to the list. The list and scroll position are retained during a session.

## Offline

**Data**

- Store list pages and visited details in Sembast: a mobile file and IndexedDB on Web.
- Use a 24-hour TTL. Fresh entries avoid the network; stale entries are shown immediately and revalidated in the background.
- Failed updates keep saved data with a notice; a detail 404 removes it.
- Cache write failures do not hide valid remote data.
- A schema version clears incompatible entries.
- System network state classifies failures, not whether to request data.

**Integrity**

- Saved details must have nonempty type names, six distinct known nonnegative integer stats, nonblank names and finite nonnegative measurements.
- Corrupt details are treated as missing: fetch the network and, if it fails, show the recoverable error without displaying corrupt saved data.
- When requests for the same key overlap, an older request cannot replace or delete an entry already changed by a later-started request.
- If the later request fails without changing the entry, an earlier valid response can still populate the cache.

**Images and Web startup**

- Viewed images use a mobile disk cache and a Web service-worker cache. Animated detail images are not stored on disk.
- The service worker also stores app resources for subsequent offline startup.
- Web startup offline requires an earlier online visit, HTTPS or localhost, and storage that has not been cleared.

## Layout and accessibility

The list uses 2, 4, 5 or 6 columns at widths below 600, 600–839, 840–1199 and 1200 dp or more; large text reduces the count. The detail is stacked below 600 dp and side by side at wider widths. Orientation is not locked. Cards and controls have accessible labels and keyboard focus; text at 200% must remain readable. The current app does not honor reduced motion; support is pending.

## Validation

Run `make check`, `make test-web` and `make build-web`. On the final release, manually verify pagination, detail, retry, visited and unvisited offline data, offline restart, browser navigation and direct URLs, keyboard, resize and landscape. Repeat on physical iOS and Android, including screen readers and enlarged text. The result of this pass on the delivered build, and its limits, are in [qa.md](qa.md).
