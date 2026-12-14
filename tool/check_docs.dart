import 'dart:io';

import 'package:yaml/yaml.dart';

/// Checks that the version and the generator keys agree across the pubspec,
/// the podspec, the README and the HTML guide. Exits with 1 on a mismatch.
void main() {
  final List<String> errors = <String>[];
  final String version = _pubspecVersion();
  final String readme = _read('README.md');
  final String guide = _read('docs/alternate_app_icon_guide.html');

  _expectOne(
    errors,
    'ios/alternate_app_icon.podspec',
    _read('ios/alternate_app_icon.podspec'),
    RegExp(r"s\.version\s*=\s*'([^']+)'"),
    version,
  );
  _expectOne(
    errors,
    'README.md (^x.y.z)',
    readme,
    RegExp(r'alternate_app_icon:\s*\^(\d+\.\d+\.\d+)'),
    version,
  );
  _expectOne(
    errors,
    'README.md (ref)',
    readme,
    RegExp(r'ref:\s*(\d+\.\d+\.\d+)'),
    version,
  );
  _expectOne(
    errors,
    'README.md (skill tree/x.y.z)',
    readme,
    RegExp(r'alternate_app_icon/tree/(\d+\.\d+\.\d+)'),
    version,
  );
  _expectOne(
    errors,
    'guide (skill tree/x.y.z)',
    guide,
    RegExp(r'alternate_app_icon/tree/(\d+\.\d+\.\d+)'),
    version,
  );
  _expectOne(
    errors,
    'guide (^x.y.z)',
    guide,
    RegExp(r'alternate_app_icon:\s*\^(\d+\.\d+\.\d+)'),
    version,
  );
  _expectOne(
    errors,
    'guide (version)',
    guide,
    RegExp(r'version (\d+\.\d+\.\d+)'),
    version,
  );
  _expectOne(
    errors,
    'guide (версія)',
    guide,
    RegExp(r'версія (\d+\.\d+\.\d+)'),
    version,
  );
  _expectOne(
    errors,
    'guide (ref)',
    guide,
    RegExp(r'ref:\s*(\d+\.\d+\.\d+)'),
    version,
  );

  for (final String key in _readmeKeys(readme)) {
    final String escaped = key.replaceAll('<', '&lt;').replaceAll('>', '&gt;');
    if (!guide.contains('<code>$escaped</code>')) {
      errors.add('Key `$key` is in the README table but not in the guide.');
    }
  }

  if (errors.isEmpty) {
    stdout.writeln('Docs are in sync (version $version).');
    return;
  }
  stderr.writeln('Docs are out of sync:');
  for (final String error in errors) {
    stderr.writeln('  - $error');
  }
  exit(1);
}

String _read(String path) => File(path).readAsStringSync();

String _pubspecVersion() {
  final YamlMap pubspec = loadYaml(_read('pubspec.yaml')) as YamlMap;
  return pubspec['version'].toString();
}

void _expectOne(
  List<String> errors,
  String where,
  String text,
  RegExp pattern,
  String version,
) {
  final List<RegExpMatch> matches = pattern.allMatches(text).toList();
  if (matches.isEmpty) {
    errors.add('$where: no version found.');
    return;
  }
  for (final RegExpMatch match in matches) {
    final String found = match.group(1) ?? '';
    if (found != version) {
      errors.add('$where: found $found, pubspec has $version.');
    }
  }
}

Iterable<String> _readmeKeys(String readme) {
  final RegExp row = RegExp(r'^\| `([^`]+)` \|', multiLine: true);
  final int start = readme.indexOf('| Key |');
  if (start < 0) {
    return <String>[];
  }
  return row.allMatches(readme.substring(start)).map((m) => m.group(1) ?? '');
}
