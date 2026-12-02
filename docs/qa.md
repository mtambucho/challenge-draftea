# QA status

## Final manual pass

The author ran the manual checklist on a physical iPhone 13, a physical Xiaomi Poco X7 and the Chrome release build. Every check listed below passed; "—" means the check does not apply to that platform and was not run there. A subsequent smoke test also passed after the cache integrity changes. The platforms and individual steps of that smoke test were not recorded.

| Check | iPhone 13 | Xiaomi Poco X7 | Chrome (Web release) |
|---|---|---|---|
| List, pagination and images; detail with data and artwork | Passes | Passes | Passes |
| Close the app, cut the network, relaunch: saved list and visited detail with images | Passes | Passes | Passes |
| Unvisited detail offline shows the offline state with Retry | Passes | Passes | Passes |
| Scrolling past the saved pages offline shows Retry, not the end of the list | Passes | Passes | Passes |
| Network failure and retry | Passes | Passes | Passes |
| Landscape / window resize | Passes | Passes | Passes |
| Enlarged text | Passes | Passes | — |
| Screen reader | Passes (VoiceOver) | Passes (TalkBack) | — |
| Browser back/forward and direct URLs | — | — | Passes |
| Keyboard only: move between cards, open a detail and go back | — | — | Passes |

On Chrome, the offline relaunch covers what the automated suite does not: the service worker serving the app shell, offline startup, navigation and image loading.

## Automated checks

`make check`, `make test-web` and `make build-web` pass locally on the delivered code, and in the [CI run of the last code change](https://github.com/mtambucho/challenge-draftea/actions/runs/46764170047/job/143060307251). The Chrome tests cover the cache against real IndexedDB; they do not exercise the service worker or a full offline restart, which is why those are covered by the manual pass above.

## Limits

- The manual pass is a hands-on check by the author, not an instrumented session: OS and browser versions and per-step observations (bounds, logs, screenshots) were not recorded.
- There is no automated end-to-end offline test and no service-worker test.
- Only Chrome was tested on the Web.
- Reduced-motion support is not implemented.
