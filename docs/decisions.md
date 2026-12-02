# Implementation decisions

| Decision | Rationale | Cost or limitation |
|---|---|---|
| API, cache and repository in `lib/data/` | Separate HTTP, persistence and cache policy | Folder boundaries rely on review |
| Cubit and constructor injection | Keep state transitions and dependencies testable | Pagination and stale updates require coordination |
| Derive artwork URLs from list ids | Avoid one detail request per card | Depends on the artwork URL convention; missing images need a placeholder |
| Cache-first with a 24-hour TTL and background revalidation | Show visited data quickly and reduce requests | Fresh entries can be up to 24 hours old |
| Number network requests and reject changes older than an accepted change for the same entry | An older response arriving late cannot persist old data as recent, or delete a newer entry | Ordering is per repository instance: it does not cover two browser tabs writing the same key |
| Clear incompatible cache schemas | Keep persistence simple | Previously saved offline data is lost on incompatible schema changes |
| Cache Web resources with a service worker | Allow subsequent offline launch | Requires an online visit and browser storage; release-build testing is needed |
| Keep displayed detail fields | Limit stored data | Additional fields require another request |
| English, dark theme and first-page refresh | Bound scope | Additional languages, themes and detail refresh are unavailable |
| Animations do not honor reduced motion | Flutter reads Android's "animation scale 0", a common developer setting, as reduce motion, which left the detail without its artwork reveal | Users requesting reduced motion still see animations; restoration is a priority |
