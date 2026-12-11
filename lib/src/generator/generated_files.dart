import 'dart:io';

/// Files the generator writes, by path from the project root.
final class GeneratedFiles {
  final Map<String, List<int>> _files = {};

  /// Adds one file.
  void add(String path, List<int> bytes) => _files[path] = bytes;

  /// Adds many files.
  void addAll(Map<String, List<int>> files) => _files.addAll(files);

  /// Writes the files that are different from the disk.
  ///
  /// Returns the paths of the written files.
  List<String> write(String projectDir) {
    final List<String> changed = [];
    for (final MapEntry<String, List<int>> entry in _files.entries) {
      final File file = File('$projectDir/${entry.key}');
      if (_isSame(file, entry.value)) {
        continue;
      }
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(entry.value);
      changed.add(entry.key);
    }
    return changed;
  }

  bool _isSame(File file, List<int> bytes) {
    if (!file.existsSync()) {
      return false;
    }
    final List<int> current = file.readAsBytesSync();
    if (current.length != bytes.length) {
      return false;
    }
    for (int i = 0; i < bytes.length; i++) {
      if (current[i] != bytes[i]) {
        return false;
      }
    }
    return true;
  }
}
