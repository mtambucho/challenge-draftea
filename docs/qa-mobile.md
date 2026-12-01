# Mobile QA — Pokédex

## Follow-up: physical iOS and Android devices

**Scope.** The report below tested revision `b380bc4`, which still drew sprites. The image pipeline was rewritten afterwards (SVG artwork, animated model in the detail, rasterizing, frame-paced queue; deliveries 10–14). The mobile checklist of section 7 was then repeated by hand on two **physical devices**, an **iPhone 13** and a **Xiaomi Poco X7**, and it passed on both. The check of section 7 with system animations off (D45) was not run. The animated model and the SVG pipeline were removed afterwards (D46, D47): this follow-up predates those changes.

| Check | iPhone 13 | Xiaomi Poco X7 |
|---|---|---|
| List, two pages, images; detail with data and artwork (F1, F2) | Passes | Passes |
| Close the app, cut the network, relaunch: saved list and visited detail with images (F3) | Passes | Passes |
| Unvisited detail offline shows "Not in your saved Pokédex" (F3) | Passes | Passes |
| Scrolling past the saved pages offline shows Retry, not the end of the list (F1, F3) | Passes | Passes |
| Reconnecting with the detail open: the still image is replaced by the animated model | Passes | Passes |
| Network without Internet: an unvisited detail shows "Can't reach the server" (section 7) | Passes | Passes |
| Landscape: list and detail (F4) | Passes | Passes |
| Enlarged text (F6) | Passes | Passes |
| Screen reader (F6) | Passes (VoiceOver) | Passes (TalkBack) |

**Limits of this follow-up.** It is a user-reported manual check: OS versions, the exact revision and individual observations (positions, bounds, logs) were not recorded. It is not known whether the revision tested includes the refactor of delivery 15 (`docs/features/15-image-pipeline-and-list-cubit.md`).

**Still pending from section 7 of the spec:**

- **System animations off** (spec, section 7; D45): on Android with "Transition animation scale" at 0 and on iOS with "Reduce motion" on, opening a detail with network still shows the Poké Ball swaying and opening, and then the animated 3D model.
- **Mobile checklist after D46 and D47** (the detail no longer follows the network: animated model, else official artwork; official artwork in the list, no SVG): not repeated on a device.
- **Web QA** (section 7) on the current pipeline: not recorded. The only record is delivery 8 (`docs/features/08-web-offline.md`), before the SVG pipeline.

The remainder of this report describes the earlier QA session on `b380bc4` and its limits at that time. Its "Not verified" table is superseded by the follow-up above.

Date: 2026-12-01. Revision tested: `b380bc4`. Criteria: the brief (`docs/challenge.pdf`), `CLAUDE.md`, and F1–F4, F6 and section 7 of `docs/spec.md`.

**Result:** the main online and offline flow passes on the Android emulator with clean test data. One visual defect at 200 % text (M01) was found, then fixed and retested on Android. iOS was checked only partially on a simulator, and its offline flow is **not verified**. No physical device was tested. A successful build is not counted as a functional test.

## Environment

| Item | Identification and scope |
|---|---|
| Host | MacBook Pro ARM64, macOS 26.5.2 (25F84) |
| SDK | FVM, Flutter 3.50.1 (ae9b586f34), Dart 3.14.0. Every Flutter command ran through `fvm flutter` |
| App | `com.mtambucho.pokedex`, 0.1.0+1, debug. Android minSdk 24, targetSdk 36 |
| Android tested | **Emulator** Pixel 8 Pro, Android 17 / API 37, ARM64, 1344 × 2992 px, 480 dpi |
| iOS tested | **Simulator** iPhone 17, iOS 26.5 |
| Physical devices | Two iPhones were listed offline by Xcode; wireless connection failed (error -27). No Android phone was connected. **None tested** |
| Tools | ADB (gestures, accessibility dumps), `simctl`, screenshots, UIAutomator |

Launch:

```sh
fvm flutter devices
fvm flutter run -d <ios-simulator-id> --no-pub
emulator -avd Pixel_8_Pro -no-snapshot-load -no-snapshot-save
fvm flutter run -d emulator-5554 --no-pub
```

### Android data isolation

The emulator's main user already held every list page and several details from earlier runs. Some sprites from #041 on were **0-byte files** although their metadata declared another length, so placeholders and decoding errors appeared. How that state was produced is unknown, and it is **not attributed to a regression**.

A temporary Android user was created with fresh storage, and the whole flow below was repeated there. All sprites downloaded correctly and no file was empty. The main user's cache was not deleted. The temporary user was removed at the end.

### Evidence

Screenshots, accessibility XML dumps, copies of the Sembast database and the image cache metadata, and launch logs were kept locally during the session. They are not part of the repository; the relevant observations and bounds are transcribed below.

## Passed

Results apply only to the device and samples listed.

| ID — criterion | Steps | Expected | Observed |
|---|---|---|---|
| A01 — Android, list and two pages, F1 | Clean profile, online: scroll the grid in overlapping steps to #080 and wait for the sprites | Names, numbers and images; pagination without losing cards | #001–080 shown with sprites. Saved pages with keys 0 and 40, all sprites 1–80 in the cache metadata, no empty files. Near #080 the page at offset 80 was prefetched too (120 items saved) |
| A02 — Android, detail, F2 | Open Bulbasaur; open Slowpoke from the scrolled list | Artwork, name, number and detail data | Bulbasaur #001, Grass/Poison, 0.7 m, 6.9 kg, total 318, artwork shown. Slowpoke loads its artwork. Charmeleon: six stats, total 405, Blaze and Solar-Power (Hidden) |
| A03 — Android, full close and offline relaunch, F3 | `am force-stop`; airplane mode, Wi-Fi and data off; check the network; `am start -W` | The app opens without a network from saved data | No app process before relaunch. `Active default network: none`, airplane 1, Wi-Fi 0, data 0. Launch reported **COLD**. The first list page shows |
| A04 — Android, 80 sprites and saved detail offline, F3 | After A03, open Bulbasaur and scroll #001–080 again | Data and images already seen are available without a network | Bulbasaur's artwork and the sprites of the first 80 cards shown offline, including Slowpoke #079 and Slowbro #080 |
| A05 — Android, unvisited detail offline, F3 | Only #001 and #079 had been visited; offline, open Ivysaur #002 | Offline state with Retry | "Not in your saved Pokédex", the explanation and "Retry" |
| A06 — Android, unsaved page and retry, F1/F3 | Offline, scroll past #120 and tap Retry; then restore the network and retry | Items kept, retry footer, no false end | Past #120: "Couldn't load more", "You're offline." and "Retry". Retrying offline keeps the footer and cards #115–120. With the network back, page key 120 is saved (before: 0, 40, 80). HTTP traffic was not captured, so the request offset was not audited directly |
| A07 — Android, back keeps scroll, F2 | From #079 open the detail and go back with the app button; repeat from #005 with Android Back | List and scroll position kept during the session | Card names, numbers and **bounds of every visible card match exactly** before and after, in both cases |
| A08 — Android, landscape and rotation while scrolled, F4 | Rotate the scrolled list portrait → landscape → portrait; repeat with the scrolled detail at 200 % | Layout by width; state and scroll kept on returning | List goes from 2 to 5 columns at the default size and returns to the same bounds. Landscape detail: artwork fixed on the left, scrolling pane on the right. Detail at 200 %: every text and bound in the dump matches before and after the rotation cycle |
| A09 — Android, list at 200 %, F4/F6 | `font_scale=2.0`, list in portrait and landscape, scroll until names are complete | Grid adapts; names not cut or overlapped | One column in portrait, three in landscape. Bulbasaur, Ivysaur, Charmander, Charmeleon and Charizard readable in the samples. The detail at 200 % failed: see M01 |
| I01 — iOS, basic list and detail, F1/F2 | Launch on the simulator, look at the first cards, open Bulbasaur | Name, number, sprites; detail with artwork | Two columns with sprites. Bulbasaur #001 with artwork, Grass/Poison, 0.7 m, 6.9 kg, total 318. Whether the data came from the network or an earlier cache was not audited |
| I02 — iOS, landscape and back, F2/F4 | Scroll the list, rotate, open Spearow, go back with the button | Usable landscape layout; same list and scroll on return | Four columns; side-by-side detail with a scrolling right pane. On return, row #021–024 is in the same visual position with the same partial rows. The numeric offset was not measured |
| I03 — iOS, close and relaunch **online** | `simctl terminate`, check it is gone, `simctl launch` | New process and list shown | New PID; list and first sprites shown. **Does not prove offline** |

## Defect found and fixed

### M01 — the back button covers the weight in the detail at 200 %

**Severity:** medium. **Requirement:** F6, text at 200 % without overlap. Confirmed on the Pixel 8 Pro **emulator**, Android 17. Not checked on iOS.

**Steps:**

1. Set the system text to 200 % (`adb shell settings put system font_scale 2.0`).
2. In portrait, open Charmeleon #005 from the list and wait for the detail.
3. Scroll the detail to the end, where the stats and abilities are.

**Expected:** the back button and the texts stay readable, without sharing space.

**Observed:** the fixed back button covers part of **"19.0 kg"**, with the scroll at rest at the bottom. Reproduced in portrait without any rotation. Stats and abilities stay reachable; navigation is not blocked. Bounds from the accessibility dump, in px:

```text
Back to Pokédex: [36,187][180,331]
19.0 kg:         [120,214][567,361]
Intersection:    [120,214][180,331] = 60 × 117 px
```

### Fix

In the stacked detail, when the system text is enlarged, the back button and the saved-data notice get a row of their own outside the scroll viewport; the row grows if the notice wraps. At the default text size the hero stays full bleed and the button floats over it, as designed (D42). The button stays mounted in the view so it keeps keyboard focus, and the side-by-side layout does not change.

### Android retest

The retest ran on a first version of the fix that reserved the row at every text size. At 200 % that version and the final one produce the same layout. The final version only restores the original layout at the default size, and is covered by widget tests; the native retest was not repeated on it.

| Check | Expected | Observed |
|---|---|---|
| Charmeleon #005, portrait, text 2.0, scroll to the bottom | No text painted under the button | Passes. Button `[36,187][180,331]`; scroll viewport `[0,367][1344,2920]`, no intersection. The weight is readable before the bottom and is clipped when it leaves the viewport, never behind the button |
| Rotate the scrolled detail at 200 % and back | Position and data kept | Passes. Every text and bound matches before and after |
| Back to the list with the app button and Android Back | Cards and scroll kept | Passes in both cases: the visible cards and their bounds match the earlier sample |

The full offline flow was not repeated for this layout change. A first debug launch after installing showed a transient assertion in `PokedexHeader` / `TextPainter` before the list appeared; a new cold start did not repeat it. Its cause is not characterized and is unrelated to M01.

## Not verified

| Case | Steps tried / expected | Observed and limit |
|---|---|---|
| iOS: two full pages and offline relaunch, F3 | Scroll #001–080 and a detail, close, cut the network, relaunch; data, images, missing detail and page Retry | Partial scroll only (images to about #025–028). Automated gestures were intermittent. The simulator offers no airplane mode or network isolation, and the host network was not cut. **All iOS offline cases are pending**; Android does not replace them |
| iOS: text at exactly 200 %, F6 | Scale to 200 % and go through list and detail | `accessibility-extra-large` was used without measuring its equivalence to 200 %. The list goes to one column; long names wrap. The whole detail was not checked |
| iOS: exact state kept on rotation, F4 | Rotate the scrolled list and detail and compare positions | The list stays scrolled and changes columns; the offset was not measured. No comparable cycle for the scrolled detail |
| VoiceOver, F6 | Turn it on and go through a card and the detail | Not available in the simulator's Accessibility settings. The accessibility tree exposes `Bulbasaur, number 1` and `Back to Pokédex`, which does not verify speech, order or focus |
| TalkBack, full pass, F6 | Go through a card and the detail; name and number announced, decorations excluded | TalkBack was enabled and connected to Google TTS, and the green focus was seen on `Back to Pokédex`. Injected gestures did not give a reproducible pass and audio was not checked. Pending |
| Network connected without Internet, section 7 | Keep Wi-Fi and block the API; an unvisited detail should show "Can't reach the server" | Not run. Airplane mode only tests the absence of any network |
| Physical devices | Repeat on physical iOS and Android | None connected and authorized. Emulator and simulator results are not extrapolated |

## Environment issues

- **First Android emulator:** the `Pixel` AVD stayed `unauthorized` for ADB even after restarting ADB. It was shut down and `Pixel_8_Pro` was used instead.
- **Corrupted earlier cache:** on the main user, Zubat #041 showed the placeholder: its cache entry declared 577 bytes but the file had 0, and Android logged `ImageDecoder$DecodeException`. With fresh storage those sprites loaded correctly. Calling it an app cache bug requires reproducing how the empty files were created.

## Restored state

Network, airplane mode, Wi-Fi and data, text size 1.0, auto-rotation and accessibility services were restored on Android, and the emulators started for this QA were shut down. On iOS the original text size and portrait orientation were restored.

## Automated checks on the current base

After rebasing on `main` (`d562c76`), `make check` passes: formatting and analysis without findings, and 508 tests (app 336, client 77, cache 33, repository 62). This does not extend the native coverage above.
