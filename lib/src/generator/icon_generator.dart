import 'dart:convert';
import 'dart:io';

import 'package:alternate_app_icon/src/generator/android/activity_source.dart';
import 'package:alternate_app_icon/src/generator/android/android_resources.dart';
import 'package:alternate_app_icon/src/generator/android/manifest_editor.dart';
import 'package:alternate_app_icon/src/generator/config/constants.dart';
import 'package:alternate_app_icon/src/generator/config/generator_config.dart';
import 'package:alternate_app_icon/src/generator/generator_exception.dart';
import 'package:alternate_app_icon/src/generator/ios/ios_icon_set.dart';
import 'package:alternate_app_icon/src/generator/ios/xcconfig_block.dart';
import 'package:alternate_app_icon/src/generator/ios/xcode_project.dart';
import 'package:alternate_app_icon/src/generator/output/dart_constants.dart';
import 'package:alternate_app_icon/src/generator/output/generated_files.dart';
import 'package:alternate_app_icon/src/generator/output/source_images.dart';
import 'package:image/image.dart';

/// What a generator run did.
final class GeneratorReport {
  /// Paths from the project root of the files that the run wrote.
  final List<String> changedFiles;

  /// Problems that do not stop the run.
  final List<String> warnings;

  /// Creates a report.
  const GeneratorReport({required this.changedFiles, required this.warnings});
}

/// Generates icon resources and configuration for one Flutter project.
final class IconGenerator {
  /// Project root: the folder with `pubspec.yaml`, `android` and `ios`.
  final String projectDir;

  /// Creates a generator for the project in [projectDir].
  const IconGenerator(this.projectDir);

  /// Reads the config, builds all files in memory and writes the files that
  /// changed.
  ///
  /// Throws [GeneratorException] before the first write when the input is
  /// invalid.
  GeneratorReport run() {
    final GeneratorConfig config = GeneratorConfig.parse(_read('pubspec.yaml'));
    ActivitySource.ensureExists(
      projectDir,
      config.activity,
      config.primaryAlias,
    );
    final GeneratedFiles files = GeneratedFiles();
    final List<String> warnings = [];
    _addManifest(files, config);
    _addIconFiles(files, config);
    _addXcconfigs(files, config, warnings);
    _addDartConstants(files, config);
    return GeneratorReport(
      changedFiles: files.write(projectDir),
      warnings: warnings,
    );
  }

  void _addManifest(GeneratedFiles files, GeneratorConfig config) {
    final ManifestEditor editor = ManifestEditor(
      activity: config.activity,
      primaryAlias: config.primaryAlias,
      icons: config.icons,
    );
    final String source = _read(GeneratorConstants.manifestPath);
    final String result = editor.apply(source);
    _rejectRemovedIcons(editor, source, config);
    files.add(GeneratorConstants.manifestPath, utf8.encode(result));
  }

  void _rejectRemovedIcons(
    ManifestEditor editor,
    String source,
    GeneratorConfig config,
  ) {
    for (final String name in editor.blockIconNames(source)) {
      if (!config.iconNames.contains(name)) {
        throw GeneratorException(
          'The icon `$name` is in the manifest but not in the config. '
          'Aliases must stay in the manifest while users may have them '
          'enabled: keep `$name` in the config.',
        );
      }
    }
  }

  void _addIconFiles(GeneratedFiles files, GeneratorConfig config) {
    final AndroidResources resources = AndroidResources(projectDir);
    for (final IconSettings icon in config.icons) {
      final Image flattenedIos = SourceImages.flattenOnWhite(
        SourceImages.load(projectDir, icon.iosPath, '${icon.name}.ios'),
      );
      files.addAll(resources.build(icon, flattenedIos));
      files.addAll(IosIconSet.build(icon, flattenedIos));
    }
  }

  void _addXcconfigs(
    GeneratedFiles files,
    GeneratorConfig config,
    List<String> warnings,
  ) {
    final XcodeProject project = XcodeProject(
      _read(GeneratorConstants.pbxprojPath),
    );
    if (project.overridesAlternateIcons) {
      warnings.add(
        '${GeneratorConstants.pbxprojPath} sets '
        '${GeneratorConstants.xcconfigKey}. It overrides the xcconfig value.',
      );
    }
    for (final String path in project.runnerXcconfigPaths()) {
      final String relative = XcodeProject.resolve(projectDir, path);
      files.add(
        relative,
        utf8.encode(XcconfigBlock.apply(_read(relative), config.iconNames)),
      );
    }
  }

  void _addDartConstants(GeneratedFiles files, GeneratorConfig config) {
    final String? output = config.dartOutput;
    if (output == null) {
      return;
    }
    files.add(output, utf8.encode(DartConstants.render(config.iconNames)));
  }

  String _read(String relativePath) {
    final File file = File('$projectDir/$relativePath');
    if (!file.existsSync()) {
      throw GeneratorException('$projectDir/$relativePath does not exist.');
    }
    return file.readAsStringSync();
  }
}
