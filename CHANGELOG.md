## 0.1.5

- Generator sources grouped by role: `config/`, `android/`, `ios/` and
  `output/`. The colour type has its own file.
- No change to the behaviour or the public API.

## 0.1.4

- pub.dev: the preview image has no text, so it stays sharp in the
  190 px package card.
- No change to the package code.

## 0.1.3

- pub.dev: a square preview image and sharper demo GIFs (540 px wide).
- No change to the package code.

## 0.1.2

- Documentation link to the published guide.
- Banner and demo GIFs on pub.dev and in the README.
- Agent skill `alternate-app-icon`, installed with `npx skills`.
- Example app: new launcher icons; the release build keeps the
  notification icon and starts.
- No change to the package code.

## 0.1.1

- Generator: the Android layers and the legacy icon are reduced by area
  averaging on alpha-premultiplied colour. Thin lines and edges stay smooth
  at every density.

## 0.1.0

- `AlternateAppIcon`: `isSupported`, `currentIcon`, `setIcon` and
  `availableIcons` with one `AlternateAppIconException`.
- Android: icon change without closing the app, through an intermediate
  launcher activity and activity aliases.
- iOS: icon change in the active state, with Swift Package Manager and
  CocoaPods support.
- Generator `dart run alternate_app_icon:generate` for the images, the
  manifest, the asset catalog, the xcconfig and the `AppIcons` constants.
