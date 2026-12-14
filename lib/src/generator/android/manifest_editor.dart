import 'package:alternate_app_icon/src/generator/config/constants.dart';
import 'package:alternate_app_icon/src/generator/config/generator_config.dart';
import 'package:alternate_app_icon/src/generator/config/icon_names.dart';
import 'package:alternate_app_icon/src/generator/generator_exception.dart';
import 'package:xml/xml.dart';
import 'package:xml/xml_events.dart';

const String _androidName = 'android:name';
const String _mainAction = 'android.intent.action.MAIN';
const String _launcherCategory = 'android.intent.category.LAUNCHER';
const String _launcherClass = GeneratorConstants.launcherActivityClass;
const String _infoCategory = 'android.intent.category.INFO';
const String _targetActivity = 'android:targetActivity';

final RegExp _iconKeyPattern = RegExp(
  '${RegExp.escape(GeneratorConstants.metaIconKey)}"\\s+android:value="([^"]+)"',
);

/// Edits the app manifest for the alternate icons.
///
/// The editor changes the text of the manifest directly. It keeps the layout
/// of all other text.
final class ManifestEditor {
  /// New class name of the launcher activity.
  final String activity;

  /// Class name that the launcher activity had before. The primary alias
  /// gets it.
  final String primaryAlias;

  /// Alternate icons.
  final List<IconSettings> icons;

  /// Creates an editor for the given launcher activity and icons.
  const ManifestEditor({
    required this.activity,
    required this.primaryAlias,
    required this.icons,
  });

  /// Returns the manifest with the launcher activity renamed.
  ///
  /// The `LAUNCHER` category moves to the aliases. The generated block follows
  /// the activity. The editor parses the XML before and after the edit.
  /// Throws [GeneratorException] if a parse is not successful or the manifest
  /// has an unexpected shape.
  String apply(String source) {
    _parse(source, 'AndroidManifest.xml');
    final String result = _insertBlock(_removeBlock(source));
    _parse(result, 'the generated AndroidManifest.xml');
    _verify(result);
    return result;
  }

  /// Returns the icon names in the generated block of [source].
  ///
  /// Returns an empty list when the block is missing or has no full marker
  /// pair.
  List<String> blockIconNames(String source) {
    final _Scan scan = _Scan(source);
    final _Element application = scan.application;
    final List<_Comment> starts = _markers(application, scan.start);
    final List<_Comment> ends = _markers(application, scan.end);
    if (_isIncompleteBlock(starts, ends)) {
      return const [];
    }
    final String block = source.substring(starts[0].stop, ends[0].start);
    return _iconKeyPattern
        .allMatches(block)
        .map((match) => match[1])
        .nonNulls
        .toList();
  }

  String _removeBlock(String source) {
    final _Scan scan = _Scan(source);
    final _Element application = scan.application;
    final List<_Comment> starts = _markers(application, scan.start);
    final List<_Comment> ends = _markers(application, scan.end);
    if (starts.isEmpty && ends.isEmpty) {
      return source;
    }
    if (_isIncompleteBlock(starts, ends)) {
      throw const GeneratorException(
        'AndroidManifest.xml has an incomplete alternate_app_icon block: '
        'keep exactly one start and one end marker.',
      );
    }
    final int from = _withoutLeadingSpace(source, starts[0].start);
    return source.substring(0, from) + source.substring(ends[0].stop);
  }

  bool _isIncompleteBlock(List<_Comment> starts, List<_Comment> ends) {
    return starts.length != 1 ||
        ends.length != 1 ||
        ends[0].start < starts[0].start;
  }

  List<_Comment> _markers(_Element application, String marker) {
    return application.comments.where((c) => c.text.trim() == marker).toList();
  }

  String _insertBlock(String source) {
    final _Scan scan = _Scan(source);
    final _Element application = scan.application;
    final String? appIcon = application.attributes['android:icon'];
    if (appIcon == null) {
      throw const GeneratorException(
        'The <application> of AndroidManifest.xml has no android:icon.',
      );
    }
    final _Element launcher = _launcher(application);
    final String originalName = launcher.attributes[_androidName] ?? '';
    final String prefix = _packagePrefix(originalName);
    final List<_Edit> edits = [
      _renameEdit(source, launcher, prefix),
      ..._categoryEdits(source, launcher, originalName),
      _Edit(
        launcher.end,
        launcher.end,
        _block(_indentOf(source, launcher), appIcon, prefix),
      ),
    ]..sort((a, b) => b.start.compareTo(a.start));
    String result = source;
    for (final _Edit edit in edits) {
      result = result.replaceRange(edit.start, edit.stop, edit.text);
    }
    return result;
  }

  _Element _launcher(_Element application) {
    final List<_Element> found = application.children
        .where((e) => e.name == 'activity')
        .where((e) => _isLauncherCandidate(e.attributes[_androidName]))
        .toList();
    if (found.isEmpty) {
      throw GeneratorException(
        'AndroidManifest.xml has no <activity> named .$activity or '
        '.$primaryAlias.',
      );
    }
    if (found.length > 1) {
      throw GeneratorException(
        'AndroidManifest.xml has both .$activity and .$primaryAlias as '
        '<activity>: keep one launcher activity.',
      );
    }
    return found.single;
  }

  bool _isLauncherCandidate(String? name) {
    return name != null &&
        (_isClass(name, activity) || _isClass(name, primaryAlias));
  }

  bool _isClass(String name, String simpleName) {
    return name == simpleName ||
        name == '.$simpleName' ||
        name.endsWith('.$simpleName');
  }

  String _packagePrefix(String name) {
    final int lastDot = name.lastIndexOf('.');
    return lastDot < 0 ? '' : name.substring(0, lastDot);
  }

  _Edit _renameEdit(String source, _Element launcher, String prefix) {
    final String tag = source.substring(launcher.start, launcher.tagStop);
    final RegExpMatch? match = RegExp('android:name\\s*=\\s*(["\'])[^"\']*\\1')
        .firstMatch(tag);
    if (match == null) {
      throw const GeneratorException(
        'The launcher <activity> has no android:name.',
      );
    }
    return _Edit(
      launcher.start + match.start,
      launcher.start + match.end,
      'android:name="$prefix.$activity"',
    );
  }

  List<_Edit> _categoryEdits(
    String source,
    _Element launcher,
    String activityName,
  ) {
    final List<_Edit> edits = [];
    bool hasInfo = false;
    for (final _Element filter in launcher.children.where(_isMainFilter)) {
      final List<_Element> categories = filter.children
          .where((e) => e.name == 'category')
          .toList();
      final bool filterHasInfo = categories.any(_isInfoCategory);
      final List<_Element> launchers = categories
          .where(_isLauncherCategory)
          .toList();
      hasInfo = hasInfo || filterHasInfo || launchers.isNotEmpty;
      edits.addAll([
        for (final _Element category in launchers)
          _launcherCategoryEdit(source, category, filterHasInfo),
      ]);
    }
    if (!hasInfo) {
      throw GeneratorException(
        'The activity $activityName has no MAIN intent filter with a '
        'LAUNCHER or INFO category.',
      );
    }
    return edits;
  }

  bool _isInfoCategory(_Element category) {
    return category.attributes[_androidName] == _infoCategory;
  }

  bool _isLauncherCategory(_Element category) {
    return category.attributes[_androidName] == _launcherCategory;
  }

  bool _isMainFilter(_Element element) {
    return element.name == 'intent-filter' &&
        element.children.any(
          (e) =>
              e.name == 'action' && e.attributes[_androidName] == _mainAction,
        );
  }

  _Edit _launcherCategoryEdit(String source, _Element category, bool drop) {
    if (!drop) {
      final String text = source
          .substring(category.start, category.end)
          .replaceFirst(_launcherCategory, _infoCategory);
      return _Edit(category.start, category.end, text);
    }
    return _Edit(
      _withoutLeadingSpace(source, category.start),
      category.end,
      '',
    );
  }

  String _indentOf(String source, _Element element) {
    final int lineStart = source.lastIndexOf('\n', element.start - 1) + 1;
    final String indent = source.substring(lineStart, element.start);
    return indent.trim().isEmpty ? indent : '    ';
  }

  String _block(String indent, String appIcon, String prefix) {
    final List<String> lines = [
      '<!-- ${GeneratorConstants.markerStart} -->',
      '<activity',
      '    android:name="${GeneratorConstants.launcherActivityClass}"',
      '    android:exported="true"',
      '    android:excludeFromRecents="true"',
      '    android:noHistory="true"',
      '    android:taskAffinity="\${applicationId}.alternate_app_icon"',
      '    android:theme="@android:style/Theme.Translucent.NoTitleBar" />',
      ..._alias(
        name: '$prefix.$primaryAlias',
        icon: appIcon,
        enabled: true,
        meta: GeneratorConstants.metaPrimaryKey,
        metaValue: 'true',
      ),
      for (final IconSettings icon in icons)
        ..._alias(
          name: '.${IconNames.aliasName(icon.name)}',
          icon: '@mipmap/${IconNames.mipmapName(icon.name)}',
          enabled: false,
          meta: GeneratorConstants.metaIconKey,
          metaValue: icon.name,
        ),
      '<!-- ${GeneratorConstants.markerEnd} -->',
    ];
    return lines.map((line) => '\n$indent$line').join();
  }

  List<String> _alias({
    required String name,
    required String icon,
    required bool enabled,
    required String meta,
    required String metaValue,
  }) {
    return [
      '<activity-alias',
      '    android:name="$name"',
      '    android:enabled="$enabled"',
      '    android:exported="true"',
      '    android:icon="$icon"',
      '    $_targetActivity="$_launcherClass">',
      '    <intent-filter>',
      '        <action android:name="$_mainAction" />',
      '        <category android:name="$_launcherCategory" />',
      '    </intent-filter>',
      '    <meta-data android:name="$meta" android:value="$metaValue" />',
      '</activity-alias>',
    ];
  }

  void _verify(String result) {
    final List<_Element> children = _Scan(result).application.children;
    final int activityIndex = children.indexWhere(_isLauncherActivity);
    final int firstAliasIndex = children.indexWhere(_isLauncherAlias);
    final int aliasCount = children.where(_isLauncherAlias).length;
    if (_isInconsistent(activityIndex, firstAliasIndex, aliasCount)) {
      throw const GeneratorException(
        'The generated manifest is inconsistent: the launcher <activity> '
        'must stand before the aliases.',
      );
    }
  }

  bool _isLauncherActivity(_Element element) {
    return element.attributes[_androidName] == _launcherClass;
  }

  bool _isLauncherAlias(_Element element) {
    return element.name == 'activity-alias' &&
        element.attributes[_targetActivity] == _launcherClass;
  }

  bool _isInconsistent(int activityIndex, int firstAliasIndex, int aliasCount) {
    return activityIndex < 0 ||
        firstAliasIndex < activityIndex ||
        aliasCount < icons.length + 1;
  }

  void _parse(String source, String label) {
    try {
      XmlDocument.parse(source);
    } on XmlException catch (error) {
      throw GeneratorException('$label is not valid XML: ${error.message}');
    }
  }

  int _withoutLeadingSpace(String source, int index) {
    int from = index;
    while (from > 0 && _isSpace(source.codeUnitAt(from - 1))) {
      from--;
    }
    return from;
  }

  bool _isSpace(int unit) =>
      unit == 0x20 || unit == 0x09 || unit == 0x0A || unit == 0x0D;
}

final class _Edit {
  final int start;
  final int stop;
  final String text;

  const _Edit(this.start, this.stop, this.text);
}

final class _Comment {
  final String text;
  final int start;
  final int stop;

  const _Comment(this.text, this.start, this.stop);
}

final class _Element {
  final String name;
  final int start;
  final int tagStop;
  final Map<String, String> attributes;
  final List<_Element> children = [];
  final List<_Comment> comments = [];
  int end;

  _Element(XmlStartElementEvent event)
    : name = event.name,
      start = event.start ?? 0,
      tagStop = event.stop ?? 0,
      end = event.stop ?? 0,
      attributes = {for (final a in event.attributes) a.name: a.value};
}

final class _Scan {
  final String start = GeneratorConstants.markerStart;
  final String end = GeneratorConstants.markerEnd;
  final List<_Element> _stack = [];
  _Element? _root;

  _Scan(String source) {
    final Iterable<XmlEvent> events = parseEvents(
      source,
      validateNesting: true,
      withLocation: true,
    );
    events.forEach(_handle);
  }

  _Element get application {
    final Iterable<_Element> found = (_root?.children ?? const <_Element>[])
        .where((e) => e.name == 'application');
    if (found.isEmpty) {
      throw const GeneratorException(
        'AndroidManifest.xml has no <application> element.',
      );
    }
    return found.first;
  }

  void _handle(XmlEvent event) {
    if (event is XmlStartElementEvent) {
      _open(event);
    } else if (event is XmlEndElementEvent) {
      _close(event);
    } else if (event is XmlCommentEvent) {
      _comment(event);
    }
  }

  void _open(XmlStartElementEvent event) {
    final _Element element = _Element(event);
    if (_stack.isEmpty) {
      _root = element;
    } else {
      _stack.last.children.add(element);
    }
    if (!event.isSelfClosing) {
      _stack.add(element);
    }
  }

  void _close(XmlEndElementEvent event) {
    _stack.last.end = event.stop ?? 0;
    _stack.removeLast();
  }

  void _comment(XmlCommentEvent event) {
    if (_stack.isEmpty) {
      return;
    }
    _stack.last.comments.add(
      _Comment(event.value, event.start ?? 0, event.stop ?? 0),
    );
  }
}
