# QA status

## Final manual pass

After the last code change (`7a55f8a`), the author repeated the manual checklist by hand on the delivered build, on physical hardware, on all three platforms. Every check passed.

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

On Chrome, the offline relaunch covers what the automated suite does not: the service worker serving the app shell, offline startup, navigation and image loading.

## Automated checks

`make check`, `make test-web` and `make build-web` pass on the same revision. The Chrome tests cover the cache against real IndexedDB; they do not exercise the service worker or a full offline restart, which is why those are covered by the manual pass above.

## Limits

- The manual pass is a hands-on check by the author, not an instrumented session: OS and browser versions and per-step observations (bounds, logs, screenshots) were not recorded.
- There is no automated end-to-end offline test and no service-worker test.
- Only Chrome was tested on the Web.
- Reduced-motion support is not implemented.

## Earlier sessions

An earlier Android emulator session verified a subset of these flows and found an overlap at 200% text that was fixed. Earlier physical-device and Web walkthroughs ran on builds that predate the current image implementation. All of them are superseded by the final pass above.
