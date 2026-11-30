# App icons — Pokédex (Draftea technical test)

An original pixel-art creature (violet, cream belly, stubby ears, curly tail), drawn for this app in 16-bit sprite style. It sits on a lime disc (#C6F432, the app accent) over the near-black background #0B0B12.
It uses no official Pokémon or Draftea logo or brand asset.

The folders mirror a Flutter project. Copy each one over the matching path:

- `ios/Runner/Assets.xcassets/AppIcon.appiconset/`: every iPhone/iPad size plus the 1024 marketing icon, with `Contents.json`. No alpha channel.
- `android/app/src/main/res/`: legacy `ic_launcher` / `ic_launcher_round` (mdpi to xxxhdpi), the adaptive icon (`mipmap-anydpi-v26`, a foreground inside the 66 % safe zone, a lime #C6F432 background, and monochrome for Android 13 themed icons).
  - `android/play_store_512.png`: the Play Store icon.
- `web/`: `favicon.png`, `favicon.ico`, `apple-touch-icon.png`, `icons/Icon-192|512.png` and `Icon-maskable-192|512.png`, using the names Flutter web expects in `manifest.json`.
- `source/`: the SVGs and 1024 PNGs. Use them to regenerate the icons or to feed `flutter_launcher_icons`:

```yaml
flutter_launcher_icons:
  image_path: design/icons/source/icon_1024.png
  android: true
  ios: true
  remove_alpha_ios: true
  adaptive_icon_background: "#C6F432"
  adaptive_icon_foreground: design/icons/source/icon_foreground_1024.png
  web:
    generate: true
    image_path: design/icons/source/icon_1024.png
    background_color: "#0B0B12"
    theme_color: "#C6F432"
```
