import 'package:alternate_app_icon/src/generator/constants.dart';
import 'package:alternate_app_icon/src/generator/generator_exception.dart';
import 'package:alternate_app_icon/src/generator/icon_names.dart';
import 'package:yaml/yaml.dart';

/// A solid colour from a `#RRGGBB` text.
final class RgbColor {
  /// Red channel, 0 to 255.
  final int red;

  /// Green channel, 0 to 255.
  final int green;

  /// Blue channel, 0 to 255.
  final int blue;

  /// Creates a colour from its three channels.
  const RgbColor(this.red, this.green, this.blue);

  /// Parses `#RRGGBB`.
  ///
  /// Returns `null` when [text] has a different shape.
  static RgbColor? tryParse(String text) {
    if (!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(text)) {
      return null;
    }
    return RgbColor(
      int.parse(text.substring(1, 3), radix: 16),
      int.parse(text.substring(3, 5), radix: 16),
      int.parse(text.substring(5, 7), radix: 16),
    );
  }
}

/// Background layer of an adaptive icon.
sealed class AndroidBackground {
  const AndroidBackground();
}

/// One colour fills the full background layer.
final class ColorBackground extends AndroidBackground {
  /// Colour of the full layer.
  final RgbColor color;

  /// Creates a solid background.
  const ColorBackground(this.color);
}

/// The background layer is a PNG, scaled to the 72 dp area.
final class ImageBackground extends AndroidBackground {
  /// PNG path relative to the project root.
  final String path;

  /// Colour of the padding around the scaled PNG.
  final RgbColor padColor;

  /// Creates a PNG background with padding of the colour [padColor].
  const ImageBackground({required this.path, required this.padColor});
}

/// One alternate icon. The name is the same on the two platforms.
final class IconSettings {
  /// Icon name as the config writes it, for example `newYear`.
  final String name;

  /// PNG 1024 of the iOS icon.
  ///
  /// The Android icon for API 25 and older uses the same PNG.
  final String iosPath;

  /// PNG 1024 of the adaptive foreground layer.
  final String foregroundPath;

  /// Adaptive background layer.
  final AndroidBackground background;

  /// Padding in dp on each side of the 108 dp canvas.
  ///
  /// The grid of the icon maps the 1024 px source to the 72 dp area.
  /// The default is 18 dp. The generator scales each layer to
  /// `108 - 2 * inset` dp and pads it to the canvas.
  final num inset;

  /// Creates the data of one icon.
  const IconSettings({
    required this.name,
    required this.iosPath,
    required this.foregroundPath,
    required this.background,
    required this.inset,
  });
}

/// The `alternate_app_icon:` section of the `pubspec.yaml` of the app.
///
/// ```yaml
/// alternate_app_icon:
///   dart_output: lib/app_icons.g.dart
///   android:
///     activity: AppActivity
///     primary_alias: MainActivity
///   icons:
///     newYear:
///       ios: assets/icons/new_year_ios.png
///       android:
///         foreground: assets/icons/new_year_fg.png
///         background: '#FFFFFF'
///         inset: 18
/// ```
///
/// `background` is a colour for the full layer or a PNG path. A PNG
/// background must have `background_pad_color` for the padding.
final class GeneratorConfig {
  /// New class name of the launcher activity, for example `AppActivity`.
  final String activity;

  /// Class name that the launcher activity had before. It is the
  /// primary alias.
  final String primaryAlias;

  /// Alternate icons in the sequence of the config.
  final List<IconSettings> icons;

  /// Path of the Dart constants file relative to the project root.
  final String? dartOutput;

  /// Creates a config from parsed values.
  const GeneratorConfig({
    required this.activity,
    required this.primaryAlias,
    required this.icons,
    this.dartOutput,
  });

  /// Reads the section from the text of a `pubspec.yaml`.
  ///
  /// Throws [GeneratorException] when the section is missing or invalid.
  factory GeneratorConfig.parse(String pubspecSource) {
    final Object? root = _load(pubspecSource);
    final Map<String, Object?> pubspec = _asMap(root, 'pubspec.yaml');
    final String section = GeneratorConstants.pubspecSection;
    if (!pubspec.containsKey(section)) {
      throw GeneratorException('pubspec.yaml has no `$section:` section.');
    }
    final Map<String, Object?> map = _asMap(pubspec[section], section);
    _rejectUnknown(map, {'dart_output', 'android', 'icons'}, section);
    final Map<String, Object?> android = _asMap(
      map['android'],
      '$section.android',
    );
    _rejectUnknown(android, {'activity', 'primary_alias'}, '$section.android');
    final String activity = _className(android, 'activity', '$section.android');
    final String alias = _className(
      android,
      'primary_alias',
      '$section.android',
    );
    if (activity == alias) {
      throw GeneratorException(
        '$section.android: `activity` and `primary_alias` must differ.',
      );
    }
    return GeneratorConfig(
      activity: activity,
      primaryAlias: alias,
      dartOutput: _optionalString(map, 'dart_output', section),
      icons: _icons(map['icons'], '$section.icons'),
    );
  }

  /// Names of the alternate icons.
  List<String> get iconNames => [for (final IconSettings i in icons) i.name];

  static Object? _load(String source) {
    try {
      return loadYaml(source);
    } on YamlException catch (error) {
      throw GeneratorException('pubspec.yaml is not valid YAML: $error');
    }
  }

  static List<IconSettings> _icons(Object? node, String path) {
    final Map<String, Object?> map = _asMap(node, path);
    if (map.isEmpty) {
      throw GeneratorException('$path needs at least one icon.');
    }
    final Set<String> seen = {};
    final List<IconSettings> icons = [];
    for (final MapEntry<String, Object?> entry in map.entries) {
      final String? problem = IconNames.problemWith(entry.key);
      if (problem != null) {
        throw GeneratorException('$path.${entry.key}: the name $problem.');
      }
      if (!seen.add(IconNames.snakeCase(entry.key))) {
        throw GeneratorException('$path.${entry.key}: duplicate icon name.');
      }
      icons.add(_icon(entry.key, entry.value, '$path.${entry.key}'));
    }
    return icons;
  }

  static IconSettings _icon(String name, Object? node, String path) {
    final Map<String, Object?> map = _asMap(node, path);
    _rejectUnknown(map, {'ios', 'android'}, path);
    final Map<String, Object?> android = _asMap(
      map['android'],
      '$path.android',
    );
    _rejectUnknown(android, {
      'foreground',
      'background',
      'background_pad_color',
      'inset',
    }, '$path.android');
    return IconSettings(
      name: name,
      iosPath: _requiredString(map, 'ios', path),
      foregroundPath: _requiredString(android, 'foreground', '$path.android'),
      background: _background(android, '$path.android'),
      inset: _inset(android, '$path.android'),
    );
  }

  static AndroidBackground _background(Map<String, Object?> map, String path) {
    final String value = _requiredString(map, 'background', path);
    final String? pad = _optionalString(map, 'background_pad_color', path);
    final RgbColor? color = RgbColor.tryParse(value);
    if (color != null) {
      if (pad != null) {
        throw GeneratorException(
          '$path.background_pad_color applies only to a PNG background.',
        );
      }
      return ColorBackground(color);
    }
    if (value.startsWith('#')) {
      throw GeneratorException('$path.background: `$value` is not #RRGGBB.');
    }
    if (pad == null) {
      throw GeneratorException(
        '$path.background_pad_color is required when background is a PNG.',
      );
    }
    final RgbColor? padColor = RgbColor.tryParse(pad);
    if (padColor == null) {
      throw GeneratorException(
        '$path.background_pad_color: `$pad` is not #RRGGBB.',
      );
    }
    return ImageBackground(path: value, padColor: padColor);
  }

  static num _inset(Map<String, Object?> map, String path) {
    final Object? value = map['inset'];
    if (value == null) {
      return GeneratorConstants.defaultInsetDp;
    }
    final num limit = GeneratorConstants.adaptiveCanvasDp / 2;
    if (value is num && _isInRange(value, limit)) {
      return value;
    }
    throw GeneratorException(
      '$path.inset must be a number from 0 up to $limit dp.',
    );
  }

  static bool _isInRange(num value, num limit) {
    return value >= 0 && value < limit;
  }

  static String _className(Map<String, Object?> map, String key, String path) {
    final String value = _requiredString(map, key, path);
    if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(value)) {
      throw GeneratorException('$path.$key: `$value` is not a class name.');
    }
    return value;
  }

  static String _requiredString(
    Map<String, Object?> map,
    String key,
    String path,
  ) {
    final String? value = _optionalString(map, key, path);
    if (value == null || value.isEmpty) {
      throw GeneratorException('$path.$key is required.');
    }
    return value;
  }

  static String? _optionalString(
    Map<String, Object?> map,
    String key,
    String path,
  ) {
    final Object? value = map[key];
    if (value == null) {
      return null;
    }
    if (value is! String) {
      throw GeneratorException('$path.$key must be a string.');
    }
    return value;
  }

  static Map<String, Object?> _asMap(Object? node, String path) {
    if (node is! Map) {
      throw GeneratorException('$path must be a map.');
    }
    return {
      for (final MapEntry<Object?, Object?> e in node.entries)
        '${e.key}': e.value,
    };
  }

  static void _rejectUnknown(
    Map<String, Object?> map,
    Set<String> allowed,
    String path,
  ) {
    for (final String key in map.keys) {
      if (!allowed.contains(key)) {
        throw GeneratorException('$path.$key is not a known option.');
      }
    }
  }
}
