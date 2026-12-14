import 'dart:convert';

import 'package:alternate_app_icon/src/generator/config/constants.dart';
import 'package:alternate_app_icon/src/generator/config/generator_config.dart';
import 'package:image/image.dart';

/// Builds the single-size `.appiconset` of one alternate iOS icon.
abstract final class IosIconSet {
  /// Builds the files of [icon] by path from the project root.
  ///
  /// [flattenedIos] is the `ios` PNG on white without an alpha channel. iOS
  /// rejects transparent app icons.
  static Map<String, List<int>> build(IconSettings icon, Image flattenedIos) {
    final String dir =
        '${GeneratorConstants.assetCatalogPath}/${icon.name}.appiconset';
    final Map<String, Object?> contents = {
      'images': [
        {
          'filename': '${icon.name}.png',
          'idiom': 'universal',
          'platform': 'ios',
          'size': '1024x1024',
        },
      ],
      'info': {'author': 'xcode', 'version': 1},
    };
    final String json = const JsonEncoder.withIndent('  ').convert(contents);
    return {
      '$dir/${icon.name}.png': encodePng(flattenedIos),
      '$dir/Contents.json': utf8.encode('$json\n'),
    };
  }
}
