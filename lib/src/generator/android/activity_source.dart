import 'dart:io';

import 'package:alternate_app_icon/src/generator/config/constants.dart';
import 'package:alternate_app_icon/src/generator/generator_exception.dart';

/// Checks the Kotlin or Java class of the launcher activity.
///
/// The generator does not rename source files.
abstract final class ActivitySource {
  /// Returns when a source file of the class [activity] is in the project.
  ///
  /// Throws [GeneratorException] when that file is missing. If a file of the
  /// class [primaryAlias] is in the project, the message holds a `git mv`
  /// command. If not, the message tells the user to make the class.
  static void ensureExists(
    String projectDir,
    String activity,
    String primaryAlias,
  ) {
    final List<String> files = _sources(projectDir);
    if (files.any((f) => _isClassFile(f, activity))) {
      return;
    }
    final String? old = files
        .where((f) => _isClassFile(f, primaryAlias))
        .firstOrNull;
    if (old == null) {
      throw GeneratorException(
        'No class `$activity` or `$primaryAlias` found under '
        '${GeneratorConstants.androidSourcePath}. Create the launcher '
        'activity class `$activity` first.',
      );
    }
    final String extension = old.substring(old.lastIndexOf('.'));
    final String renamed =
        '${old.substring(0, old.lastIndexOf('/') + 1)}$activity$extension';
    throw GeneratorException(
      'The launcher activity class `$activity` does not exist. Run in '
      '$projectDir:\n  git mv $old $renamed\n'
      'then rename the class inside the file to `$activity`.',
    );
  }

  static List<String> _sources(String projectDir) {
    final Directory root = Directory(
      '$projectDir/${GeneratorConstants.androidSourcePath}',
    );
    if (!root.existsSync()) {
      return const [];
    }
    final String prefix = '$projectDir/';
    return [
      for (final FileSystemEntity entity in root.listSync(recursive: true))
        if (entity is File && _isSource(entity.path))
          entity.path.substring(prefix.length),
    ]..sort();
  }

  static bool _isSource(String path) =>
      path.endsWith('.kt') || path.endsWith('.java');

  static bool _isClassFile(String path, String className) {
    return path.endsWith('/$className.kt') || path.endsWith('/$className.java');
  }
}
