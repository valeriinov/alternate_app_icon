import 'dart:io';

import 'package:alternate_app_icon/src/generator/constants.dart';
import 'package:alternate_app_icon/src/generator/generator_exception.dart';
import 'package:image/image.dart';

/// Loads and normalises the PNG inputs of the generator.
abstract final class SourceImages {
  /// Reads a PNG 1024 x 1024 as RGBA.
  ///
  /// [setting] names the config key in error messages.
  static Image load(String projectDir, String path, String setting) {
    final File file = File(_resolve(projectDir, path));
    if (!file.existsSync()) {
      throw GeneratorException('$setting: file `$path` does not exist.');
    }
    final Image? decoded = decodePng(file.readAsBytesSync());
    if (decoded == null) {
      throw GeneratorException('$setting: `$path` is not a valid PNG.');
    }
    const int size = GeneratorConstants.sourceSize;
    if (decoded.width != size || decoded.height != size) {
      throw GeneratorException(
        '$setting: `$path` is ${decoded.width}x${decoded.height}, '
        'it must be ${size}x$size.',
      );
    }
    return decoded.convert(numChannels: 4);
  }

  /// Returns [source] on a white RGB canvas, without an alpha channel.
  static Image flattenOnWhite(Image source) {
    final Image canvas = Image(width: source.width, height: source.height);
    fill(canvas, color: ColorRgb8(255, 255, 255));
    compositeImage(canvas, source);
    return canvas;
  }

  static String _resolve(String projectDir, String path) {
    return File(path).isAbsolute ? path : '$projectDir/$path';
  }
}
