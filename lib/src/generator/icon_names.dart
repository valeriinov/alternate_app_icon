/// Validation and derived names for one icon name.
abstract final class IconNames {
  static final RegExp _pattern = RegExp(r'^[a-z][a-zA-Z0-9]*$');

  static const Set<String> _reserved = {
    'assert',
    'break',
    'case',
    'catch',
    'class',
    'const',
    'continue',
    'default',
    'do',
    'else',
    'enum',
    'extends',
    'false',
    'final',
    'finally',
    'for',
    'if',
    'in',
    'is',
    'new',
    'null',
    'rethrow',
    'return',
    'super',
    'switch',
    'this',
    'throw',
    'true',
    'try',
    'var',
    'void',
    'while',
    'with',
  };

  static const Set<String> _objectMembers = {
    'hashCode',
    'toString',
    'runtimeType',
    'noSuchMethod',
  };

  static const String _roundName = 'round';

  static const List<String> _layerSuffixes = ['_foreground', '_background'];

  /// Returns why [name] is not a correct icon name.
  ///
  /// Returns `null` when the name is correct.
  static String? problemWith(String name) {
    if (!_pattern.hasMatch(name)) {
      return 'must be lowerCamelCase letters and digits';
    }
    if (_reserved.contains(name)) {
      return 'is a reserved Dart word';
    }
    if (_objectMembers.contains(name)) {
      return 'clashes with a member of Object in the generated AppIcons';
    }
    if (name == _roundName) {
      return 'would overwrite the ic_launcher_round resource';
    }
    final String snake = snakeCase(name);
    if (_layerSuffixes.any('_$snake'.endsWith)) {
      return 'must not end with Foreground or Background';
    }
    return null;
  }

  /// `newYear` becomes `NewYear`.
  static String pascalCase(String name) {
    return name[0].toUpperCase() + name.substring(1);
  }

  /// `newYear` becomes `new_year`.
  static String snakeCase(String name) {
    final StringBuffer buffer = StringBuffer();
    for (final String char in name.split('')) {
      if (char != char.toLowerCase()) {
        buffer.write('_');
      }
      buffer.write(char.toLowerCase());
    }
    return buffer.toString();
  }

  /// Alias class name without the leading dot: `AlternateAppIconNewYear`.
  static String aliasName(String name) => 'AlternateAppIcon${pascalCase(name)}';

  /// Resource name of the icon: `ic_launcher_new_year`.
  static String mipmapName(String name) => 'ic_launcher_${snakeCase(name)}';
}
