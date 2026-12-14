import 'package:alternate_app_icon/src/generator/config/constants.dart';
import 'package:alternate_app_icon/src/generator/generator_exception.dart';

/// Writes the alternate icon names into the text of an xcconfig file.
abstract final class XcconfigBlock {
  static const String _start = '// ${GeneratorConstants.markerStart}';
  static const String _end = '// ${GeneratorConstants.markerEnd}';

  /// Returns [text] with the block that lists [names], replacing a block
  /// that already exists or appending a new one.
  static String apply(String text, List<String> names) {
    const String key = GeneratorConstants.xcconfigKey;
    final String block = '$_start\n$key = ${names.join(' ')}\n$_end\n';
    final int start = text.indexOf(_start);
    final int end = text.indexOf(_end);
    if (start < 0 && end < 0) {
      return _append(text, block);
    }
    if (start < 0 || end < start) {
      throw const GeneratorException(
        'An xcconfig file has an incomplete alternate_app_icon block: '
        'keep one start and one end marker.',
      );
    }
    int stop = end + _end.length;
    if (stop < text.length && text[stop] == '\n') {
      stop++;
    }
    return text.replaceRange(start, stop, block);
  }

  static String _append(String text, String block) {
    if (text.isEmpty) {
      return block;
    }
    final String terminated = text.endsWith('\n') ? text : '$text\n';
    return '$terminated\n$block';
  }
}
