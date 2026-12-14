# alternate_app_icon

![alternate_app_icon](https://raw.githubusercontent.com/valeriinov/alternate_app_icon/main/docs/media/banner.png)

Change the launcher icon of a Flutter app at runtime on Android and iOS.

```dart
await AlternateAppIcon.setIcon(AppIcons.newYear);
await AlternateAppIcon.setIcon(null); // back to the primary icon
```

- One icon name works on both platforms.
- On Android the app does not close when the icon changes. This holds on the
  screen, in the background, behind the photo picker and the camera.
- App Links, notifications and the home-screen shortcut keep working.
- A generator cuts the icon images and writes the manifest, the asset catalog
  and the Dart constants.

## Demo

| Android | iOS |
|---|---|
| <img src="https://raw.githubusercontent.com/valeriinov/alternate_app_icon/main/screenshots/android.gif" width="260" alt="The icon changes on Android"> | <img src="https://raw.githubusercontent.com/valeriinov/alternate_app_icon/main/screenshots/ios.gif" width="260" alt="The icon changes on iOS"> |

## Install

```yaml
dependencies:
  alternate_app_icon: ^0.1.4
```

Or use the git tag:

```yaml
dependencies:
  alternate_app_icon:
    git:
      url: https://github.com/valeriinov/alternate_app_icon
      ref: 0.1.4
```

Flutter minimum:

- 3.50.2 for `flutter run` and `flutter test integration_test` with icon
  aliases. Older versions do not find a launcher activity that is an
  `activity-alias`.
- 3.47.5 builds the APK only.

## Usage

```dart
final bool supported = await AlternateAppIcon.isSupported();
final String? current = await AlternateAppIcon.currentIcon(); // null: primary
final List<String> names = await AlternateAppIcon.availableIcons();
await AlternateAppIcon.setIcon('newYear');
```

`availableIcons()` lists the alternate icons only. The primary icon is not in
the list. An error is an `AlternateAppIconException` with a
`AlternateAppIconFailure` reason: `unsupported`, `unknownIcon` or `platform`.

## Generator

Add the section `alternate_app_icon:` to the `pubspec.yaml` of the app:

```yaml
alternate_app_icon:
  dart_output: lib/app_icons.g.dart
  android:
    activity: AppActivity
    primary_alias: MainActivity
  icons:
    newYear:
      ios: assets/new_year_ios.png
      android:
        foreground: assets/new_year_foreground.png
        background: '#C62828'
        inset: 18
```

Run it from the app folder:

```sh
dart run alternate_app_icon:generate
dart run alternate_app_icon:generate --project path/to/app
```

| Key | Meaning |
|---|---|
| `dart_output` | Path of the generated `AppIcons` constants. |
| `android.activity` | New class name of the launcher activity, for example `AppActivity`. |
| `android.primary_alias` | Former name of the launcher activity, for example `MainActivity`. The primary alias takes this name. |
| `icons.<name>` | Icon name in lowerCamelCase. The same name is used on both platforms. |
| `icons.<name>.ios` | PNG 1024 x 1024 of the iOS icon. |
| `icons.<name>.android.foreground` | PNG 1024 x 1024 of the adaptive foreground layer. |
| `icons.<name>.android.background` | `#RRGGBB` colour or PNG 1024 x 1024. |
| `icons.<name>.android.background_pad_color` | `#RRGGBB`. Required for a PNG background. It fills the area around the scaled PNG. |
| `icons.<name>.android.inset` | Inset in dp. Default 18. |

Both adaptive layers are scaled to `108 - 2 * inset` dp on the 108 dp canvas.

The generator writes:

- `mipmap-*` images and
  `mipmap-anydpi-v26/ic_launcher_<snake_case_name>.xml` for each icon.
- A legacy PNG for Android before API 26. The generator cuts it from the `ios`
  PNG, not from the Android layers.
- The block between `<!-- alternate_app_icon:start -->` and
  `<!-- alternate_app_icon:end -->` in `AndroidManifest.xml`.
- `ios/Runner/Assets.xcassets/<name>.appiconset`.
- The line `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` between
  `// alternate_app_icon:start` and `// alternate_app_icon:end` in every
  `ios/Flutter/*.xcconfig` that Runner uses.
- The `AppIcons` constants.

A second run without changes changes nothing. The generator never deletes the
resources of an icon. It fails when an icon leaves the config, because the
alias of that icon must stay in the manifest. It warns when the Xcode project
sets the alternate icon names itself.

### Rename the launcher activity once

The primary icon becomes an `activity-alias` with the old name of the launcher
activity. The home-screen shortcut of the user survives the app update because
the component name stays the same. The class itself needs a new name. The
generator stops with the command when it cannot find the class:

```sh
git mv android/app/src/main/kotlin/com/example/app/MainActivity.kt \
       android/app/src/main/kotlin/com/example/app/AppActivity.kt
```

Rename the class inside the file too. Do this once, before the first run.

## Manual setup without the generator

Android. Change the launcher activity to `MAIN` with `INFO`. Add the block
below after it. The `<activity>` of the package must stand before every alias.

```xml
<activity android:name=".AppActivity" android:exported="true" ...>
    <intent-filter>
        <action android:name="android.intent.action.MAIN" />
        <category android:name="android.intent.category.INFO" />
    </intent-filter>
</activity>
<!-- alternate_app_icon:start -->
<activity
    android:name="io.github.valeriinov.alternate_app_icon.AlternateAppIconLauncherActivity"
    android:exported="true"
    android:excludeFromRecents="true"
    android:noHistory="true"
    android:taskAffinity="${applicationId}.alternate_app_icon"
    android:theme="@android:style/Theme.Translucent.NoTitleBar" />
<activity-alias
    android:name=".MainActivity"
    android:enabled="true"
    android:exported="true"
    android:icon="@mipmap/ic_launcher"
    android:targetActivity="io.github.valeriinov.alternate_app_icon.AlternateAppIconLauncherActivity">
    <intent-filter>
        <action android:name="android.intent.action.MAIN" />
        <category android:name="android.intent.category.LAUNCHER" />
    </intent-filter>
    <meta-data android:name="alternate_app_icon.primary" android:value="true" />
</activity-alias>
<activity-alias
    android:name=".AlternateAppIconNewYear"
    android:enabled="false"
    android:exported="true"
    android:icon="@mipmap/ic_launcher_new_year"
    android:targetActivity="io.github.valeriinov.alternate_app_icon.AlternateAppIconLauncherActivity">
    <intent-filter>
        <action android:name="android.intent.action.MAIN" />
        <category android:name="android.intent.category.LAUNCHER" />
    </intent-filter>
    <meta-data android:name="alternate_app_icon.icon" android:value="newYear" />
</activity-alias>
<!-- alternate_app_icon:end -->
```

The primary alias carries `alternate_app_icon.primary`. Each alternate alias
carries `alternate_app_icon.icon` with the icon name.

iOS.

1. Add `ios/Runner/Assets.xcassets/newYear.appiconset`. The set has one
   1024 x 1024 image with `"idiom": "universal"`, `"platform": "ios"` and
   `"size": "1024x1024"`.
2. Add this line to every `ios/Flutter/*.xcconfig` that Runner uses:

   ```
   ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES = newYear
   ```

## Limitations

- Some launchers draw the application icon, not the alias icon, in the
  notification card.
- Never remove an alias from the manifest while users can have the primary
  alias disabled. The app would have no icon.
- iOS shows a system alert that the icon changed. `setIcon` completes after
  the user taps OK.
- The system writes that alert in the language of the device. The language
  of the app, set in the app or in the iOS Settings of the app, does not
  change it. No public API changes the text of the alert.
- On iOS, `setIcon` waits until the app is active when the app is not active.
  While one request waits or runs, a new request joins the queue. The last
  request wins. Each earlier request completes without a change.
- A launch through an icon alias brings a running app to the front. The app
  keeps its state, and the extras of that launch do not reach the app.
  After a force stop, the launch starts the app again with its extras, so
  `flutter run --route` works.

## Restore the primary icon after an interrupted test

An interrupted test can leave an alternate icon on. The adb shell cannot change
the state of a component, so use one of these ways:

- Call `AlternateAppIcon.setIcon(null)`. The integration test of the example
  does this in `tearDown`.
- Uninstall the app. The next install starts with the states of the manifest:

  ```sh
  adb uninstall io.github.valeriinov.alternate_app_icon_example
  ```

Use the application id of your app.

## Agent skill

The skill `alternate-app-icon` lets a coding agent do the setup for you. It
adds the package, renames the launcher activity, writes the config, runs the
generator, adds an icon, and connects the icon change to your app code. It
follows the architecture and the names of your project.

Install it with [npx skills](https://github.com/vercel-labs/skills), pinned to
the package version:

```sh
npx skills add https://github.com/valeriinov/alternate_app_icon/tree/0.1.4
```

Then ask your agent, for example: "add an Easter icon".

## Guide

The full guide with the Android scheme, setup, API and troubleshooting is at
[valeriinov.github.io/alternate_app_icon](https://valeriinov.github.io/alternate_app_icon/alternate_app_icon_guide.html)
(source: [docs/alternate_app_icon_guide.html](docs/alternate_app_icon_guide.html)).

## License

MIT.
