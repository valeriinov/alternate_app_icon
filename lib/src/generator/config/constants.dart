/// Names, sizes and paths shared by the parts of the icon generator.
abstract final class GeneratorConstants {
  /// Name of the section in the consumer `pubspec.yaml`.
  static const String pubspecSection = 'alternate_app_icon';

  /// Text of the comment that opens a generated block.
  static const String markerStart = 'alternate_app_icon:start';

  /// Text of the comment that closes a generated block.
  static const String markerEnd = 'alternate_app_icon:end';

  /// Class of the intermediate activity declared by the plugin.
  static const String launcherActivityClass =
      'io.github.valeriinov.alternate_app_icon.'
      'AlternateAppIconLauncherActivity';

  /// Meta-data key that names an alternate icon on its alias.
  static const String metaIconKey = 'alternate_app_icon.icon';

  /// Meta-data key that marks the primary alias.
  static const String metaPrimaryKey = 'alternate_app_icon.primary';

  /// Android resource directory relative to the project root.
  static const String androidResPath = 'android/app/src/main/res';

  /// Manifest path relative to the project root.
  static const String manifestPath = 'android/app/src/main/AndroidManifest.xml';

  /// Directory with the Kotlin and Java sources of the app.
  static const String androidSourcePath = 'android/app/src/main';

  /// Asset catalog path relative to the project root.
  static const String assetCatalogPath = 'ios/Runner/Assets.xcassets';

  /// Xcode project file relative to the project root.
  static const String pbxprojPath = 'ios/Runner.xcodeproj/project.pbxproj';

  /// Build setting that lists the alternate icon sets.
  static const String xcconfigKey =
      'ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES';

  /// Side of every source PNG in pixels.
  static const int sourceSize = 1024;

  /// Side of the adaptive icon canvas in dp.
  static const int adaptiveCanvasDp = 108;

  /// Side of the pre-API-26 icon in dp.
  static const int legacyIconDp = 48;

  /// Default padding around a layer in dp: the design grid maps the
  /// 1024 px source to the 72 dp visible part of the 108 dp canvas.
  static const int defaultInsetDp = 18;

  /// Android densities with their scale to mdpi.
  static const List<({String name, double scale})> densities = [
    (name: 'mdpi', scale: 1),
    (name: 'hdpi', scale: 1.5),
    (name: 'xhdpi', scale: 2),
    (name: 'xxhdpi', scale: 3),
    (name: 'xxxhdpi', scale: 4),
  ];
}
