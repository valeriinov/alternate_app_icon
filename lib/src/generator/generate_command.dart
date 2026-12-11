import 'dart:io';

import 'package:alternate_app_icon/src/generator/generator_exception.dart';
import 'package:alternate_app_icon/src/generator/icon_generator.dart';

const String _usage = '''
Usage: dart run alternate_app_icon:generate [--project <dir>]

Reads the `alternate_app_icon:` section of <dir>/pubspec.yaml and writes the
icon resources, the manifest block, the iOS icon sets and the constants.
<dir> defaults to the current directory.''';

/// Runs the `generate` command and returns its exit code.
///
/// Writes the result to [out] and problems to [err].
int runGenerateCommand(
  List<String> arguments, {
  required StringSink out,
  required StringSink err,
  String currentDirectory = '.',
}) {
  if (arguments.contains('--help') || arguments.contains('-h')) {
    out.writeln(_usage);
    return 0;
  }
  final String? projectDir = _projectDir(arguments, currentDirectory);
  if (projectDir == null) {
    err.writeln(_usage);
    return 64;
  }
  try {
    final GeneratorReport report = IconGenerator(projectDir).run();
    for (final String warning in report.warnings) {
      err.writeln('Warning: $warning');
    }
    if (report.changedFiles.isEmpty) {
      out.writeln('Nothing changed.');
    }
    for (final String file in report.changedFiles) {
      out.writeln('Wrote $file');
    }
    return 0;
  } on GeneratorException catch (error) {
    err.writeln('Error: ${error.message}');
    return 1;
  } on FileSystemException catch (error) {
    err.writeln('Error: ${error.message}${_pathSuffix(error.path)}');
    return 1;
  }
}

String _pathSuffix(String? path) {
  if (path == null || path.isEmpty) {
    return '';
  }
  return ': $path';
}

String? _projectDir(List<String> arguments, String currentDirectory) {
  if (arguments.isEmpty) {
    return currentDirectory;
  }
  if (arguments.length == 2 && arguments[0] == '--project') {
    return arguments[1];
  }
  if (arguments.length == 1 && arguments[0].startsWith('--project=')) {
    return arguments[0].substring('--project='.length);
  }
  return null;
}
