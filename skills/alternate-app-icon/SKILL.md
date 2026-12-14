---
name: alternate-app-icon
description: Set up the alternate_app_icon package in a Flutter app, add an alternate launcher icon, and connect the icon change to the place where the app decides which icon to show. Safe to run twice. Use for "add alternate app icons", "add a holiday icon", "add an Easter icon", "switch the app icon at runtime", "подключи alternate_app_icon", "добавь праздничную иконку", "смена иконки приложения", "додай святкову іконку".
---

This skill does the steps of the package README in the app of the user. It has
four tasks. Take the task from the request; when it is not clear, ask once.

1. Set up: the package is not in `pubspec.yaml`. Do sections 1 to 5.
2. Add an icon: the `alternate_app_icon:` section exists. Do sections 3, 4 and 5.
3. Connect the change: the icons exist, the app code does not call
   `AlternateAppIcon` yet. Do section 6.
4. Restore the primary icon on a device: do section 7.

Every step reads the current state first and changes a file only when the check
fails. Never overwrite a value that exists: leave it and report it.

## 0. Check the project

- `pubspec.yaml` has `flutter:` under `dependencies:`. If not, stop: the skill
  runs at the root of a Flutter app.
- Use `fvm` as a command prefix only when the project has `.fvmrc` or `.fvm/`.
- Read `AGENTS.md`, `CLAUDE.md` or the project rules when they exist. The
  project rules win over every example in this skill: names, folders, layers,
  test style.
- `flutter --version` is 3.50.2 or later. An older Flutter builds the APK, but
  `flutter run` does not find a launcher activity that is an `activity-alias`.
  Tell the user when the version is older.

## 1. Add the package

- `pubspec.yaml` has `alternate_app_icon` → skip.
- Else run `flutter pub add alternate_app_icon`. When `skills-lock.json` of the
  project has a `ref` for this skill, use `alternate_app_icon:^<ref>` instead:
  the skill and the package have the same version.

## 2. Rename the launcher activity once

The primary icon becomes an `activity-alias` with the old name of the launcher
activity. The home-screen shortcut of each user stays because the component
name stays. The Kotlin or Java class gets a new name.

- Find the launcher activity in `android/app/src/main/AndroidManifest.xml`.
  Its name is usually `.MainActivity`.
- A class named as `android.activity` in the config exists already → skip.
- Else ask the user for the new name; offer `AppActivity`. Run `git mv` on the
  file and rename the class inside it. Never create a second class.

## 3. Get the images

An icon needs:

| Key | What |
|---|---|
| `ios` | PNG 1024 x 1024, opaque. |
| `android.foreground` | PNG 1024 x 1024 with transparency: the adaptive foreground layer. |
| `android.background` | `#RRGGBB`, or a PNG 1024 x 1024. A PNG needs `background_pad_color`. |

- The images come from the user or the designer. Never draw an icon yourself
  unless the user asks.
- Put them in the folder where the project keeps its other images. Ask when
  there is no such folder.
- Tell the designer two facts when you ask for the layers. The launcher crops
  the outer part of each layer to its own shape. Some launchers move the
  foreground against the background (a parallax). So the important details
  stand in the centre 66 dp of the 108 dp canvas, and the background is plain.

## 4. Write the config

Add or extend the section in `pubspec.yaml`:

```yaml
alternate_app_icon:
  dart_output: lib/app_icons.g.dart
  android:
    activity: AppActivity
    primary_alias: MainActivity
  icons:
    springSale:
      ios: assets/icons/spring_sale_ios.png
      android:
        foreground: assets/icons/spring_sale_foreground.png
        background: '#2E7D32'
        inset: 18
```

- The icon name is lowerCamelCase and the same on both platforms.
- `dart_output` follows the folder of the generated files of the project.
- Never remove an icon from `icons:`. Users can have its alias on, and the
  generator stops when an icon leaves the config. To retire an icon, remove
  it from the decision in the app code.

## 5. Generate and check

```sh
dart run alternate_app_icon:generate
```

- The generator writes the mipmaps, the manifest block, the asset catalog
  set, the xcconfig line and the `AppIcons` constants. A second run without
  changes changes nothing.
- It stops with a message when the launcher class is missing (section 2) or
  an icon left the config (section 4). Fix the cause; never edit the
  generated block by hand.
- It warns when the Xcode project sets the alternate icon names itself.
  Remove `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` from the
  Xcode project, then run again.
- Run the static analysis of the project and the tests.
- Commit the generated files with the config. They are part of the app.

## 6. Connect the change

The package changes the icon. The app decides which icon to show. That
decision is different in each project. Ask the user where it comes from:

- a value from the backend or a remote config;
- a date range in the app;
- a choice of the user on a settings screen.

Then follow the project, never a new pattern:

- Find how the project wraps other platform plugins: an adapter, a service, a
  repository, a plain class. Wrap `AlternateAppIcon` the same way, in the same
  layer and folder. Use the project names for the new class.
- The wrapper takes the domain value of the project and maps it to an
  `AppIcons` constant. A value the app does not know maps to `null`, the
  primary icon.
- Call `setIcon` only when the target differs from `currentIcon()`. iOS
  shows a system alert on each change, and `setIcon` completes after the user
  taps OK.
- Catch `AlternateAppIconException` in the wrapper. Report it the way the
  project reports other platform errors. An icon change is not worth an error
  screen.
- Call it where the decision value becomes known, for example after the
  settings load. Never block the start of the app on it.
- Test the wrapper and the caller with the test style of the project. Mock the
  wrapper in the tests of the caller.

Ask the user before each choice the project does not settle.

## 7. Restore the primary icon on a device

An interrupted test can leave an alternate icon on. The adb shell cannot change
the state of a component.

- Call `AlternateAppIcon.setIcon(null)` from the app, for example in the
  `tearDown` of an integration test.
- Or uninstall the app. The next install starts with the states of the
  manifest.

## Report

One line for each section: done, skipped (with the reason), or left to the
user (with the reason). Name every file this skill changed.
