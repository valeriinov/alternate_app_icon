import 'dart:io';

import 'package:alternate_app_icon/src/generator/config/constants.dart';
import 'package:alternate_app_icon/src/generator/generator_exception.dart';

/// Reads `project.pbxproj` for the xcconfig files of the Runner target.
final class XcodeProject {
  /// Text of `project.pbxproj`.
  final String source;

  /// Creates a reader for the text of a `project.pbxproj`.
  const XcodeProject(this.source);

  /// Tells if a build configuration of the Runner target sets the alternate
  /// icon names in its `buildSettings`.
  ///
  /// Such a value overrides the xcconfig value.
  bool get overridesAlternateIcons {
    return _runnerConfigurations()
        .map(_buildSettings)
        .any((settings) => settings.contains(GeneratorConstants.xcconfigKey));
  }

  /// Returns the xcconfig paths that the Runner build configurations name.
  ///
  /// A path is relative to the `ios` folder, as the file writes it.
  List<String> runnerXcconfigPaths() {
    final Set<String> paths = _runnerConfigurations()
        .map(_xcconfigPath)
        .nonNulls
        .toSet();
    if (paths.isEmpty) {
      throw const GeneratorException(
        'No build configuration of the Runner target references an '
        'xcconfig file in ios/Runner.xcodeproj/project.pbxproj.',
      );
    }
    return paths.toList();
  }

  /// Returns the path of the xcconfig file in the project that [path] names.
  ///
  /// Throws [GeneratorException] when the file is missing.
  static String resolve(String projectDir, String path) {
    final String direct = 'ios/$path';
    if (File('$projectDir/$direct').existsSync()) {
      return direct;
    }
    final String base = path.substring(path.lastIndexOf('/') + 1);
    final String flutter = 'ios/Flutter/$base';
    if (File('$projectDir/$flutter').existsSync()) {
      return flutter;
    }
    throw GeneratorException(
      'The xcconfig file `$path` of the Runner target does not exist under '
      '$projectDir/ios.',
    );
  }

  List<String> _runnerConfigurations() {
    final String target = _runnerTarget();
    final String listId = _firstGroup(
      target,
      RegExp(r'buildConfigurationList = ([0-9A-Fa-f]{24})'),
      'the build configuration list of the Runner target',
    );
    final String configs = _firstGroup(
      _object(listId),
      RegExp(r'buildConfigurations = \(([^)]*)\)'),
      'the build configurations of the Runner target',
    );
    return [
      for (final RegExpMatch id in RegExp(
        r'[0-9A-Fa-f]{24}',
      ).allMatches(configs))
        _object(id[0] ?? ''),
    ];
  }

  String _buildSettings(String configuration) {
    final int open = configuration.indexOf(RegExp(r'buildSettings = \{'));
    if (open < 0) {
      return '';
    }
    return _balanced(configuration, configuration.indexOf('{', open));
  }

  String? _xcconfigPath(String configuration) {
    final RegExpMatch? ref = RegExp(
      r'baseConfigurationReference = ([0-9A-Fa-f]{24})',
    ).firstMatch(configuration);
    final String? id = ref?[1];
    if (id == null) {
      return null;
    }
    final String raw = _firstGroup(
      _object(id),
      RegExp(r'\bpath = ("[^"]*"|[^;]*);'),
      'the path of the xcconfig file $id',
    );
    return raw.trim().replaceAll('"', '');
  }

  String _runnerTarget() {
    final RegExp header = RegExp(r'([0-9A-Fa-f]{24}) /\* Runner \*/ = \{');
    for (final RegExpMatch match in header.allMatches(source)) {
      final String body = _balanced(source, match.end - 1);
      if (body.contains('isa = PBXNativeTarget;')) {
        return body;
      }
    }
    throw const GeneratorException(
      'ios/Runner.xcodeproj/project.pbxproj has no native target `Runner`.',
    );
  }

  String _object(String id) {
    final RegExpMatch? match = RegExp('$id(?: /\\*.*?\\*/)? = \\{')
        .firstMatch(source);
    if (match == null) {
      throw GeneratorException(
        'ios/Runner.xcodeproj/project.pbxproj has no object $id.',
      );
    }
    return _balanced(source, match.end - 1);
  }

  String _firstGroup(String text, RegExp pattern, String what) {
    final String? value = pattern.firstMatch(text)?[1];
    if (value == null) {
      throw GeneratorException(
        'ios/Runner.xcodeproj/project.pbxproj has no $what.',
      );
    }
    return value;
  }

  String _balanced(String text, int open) {
    int depth = 0;
    bool inString = false;
    bool escaped = false;
    for (int i = open; i < text.length; i++) {
      final String char = text[i];
      if (escaped) {
        escaped = false;
      } else if (inString && char == r'\') {
        escaped = true;
      } else if (char == '"') {
        inString = !inString;
      } else if (!inString) {
        depth += _depthChange(char);
      }
      if (depth == 0) {
        return text.substring(open, i + 1);
      }
    }
    throw const GeneratorException(
      'ios/Runner.xcodeproj/project.pbxproj has unbalanced braces.',
    );
  }

  int _depthChange(String char) {
    if (char == '{') {
      return 1;
    }
    return char == '}' ? -1 : 0;
  }
}
