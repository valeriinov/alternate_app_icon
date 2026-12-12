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
