import 'dart:io';
import 'dart:math' as math;

import 'package:alternate_app_icon/src/generator/config/constants.dart';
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

  /// Returns [source] reduced to [size] x [size] by area averaging.
  ///
  /// Each output pixel is the mean of the source area under it, with
  /// fractional weights at the borders, so thin lines and edges keep smooth
  /// anti-aliasing. The mean runs on alpha-premultiplied colour: transparent
  /// pixels add no colour fringe.
  static Image downscale(Image source, int size) {
    final int width = source.width;
    final int height = source.height;
    final List<List<double>> premultiplied = [
      for (int channel = 0; channel < 4; channel++)
        List<double>.filled(width * height, 0),
    ];
    for (final Pixel pixel in source) {
      final int index = pixel.y * width + pixel.x;
      final double alpha = pixel.aNormalized.toDouble();
      premultiplied[0][index] = pixel.rNormalized * alpha;
      premultiplied[1][index] = pixel.gNormalized * alpha;
      premultiplied[2][index] = pixel.bNormalized * alpha;
      premultiplied[3][index] = alpha;
    }
    final List<_Tap> columns = _taps(width, size);
    final List<_Tap> rows = _taps(height, size);
    final Image result = Image(
      width: size,
      height: size,
      numChannels: source.numChannels,
    );
    final List<double> sums = List<double>.filled(4, 0);
    for (int y = 0; y < size; y++) {
      for (int x = 0; x < size; x++) {
        sums.fillRange(0, 4, 0);
        _accumulate(premultiplied, width, rows[y], columns[x], sums);
        _store(result.getPixel(x, y), sums);
      }
    }
    return result;
  }

  static List<_Tap> _taps(int sourceLength, int size) {
    final double step = sourceLength / size;
    return [
      for (int index = 0; index < size; index++)
        _Tap.cover(index * step, (index + 1) * step),
    ];
  }

  static void _accumulate(
    List<List<double>> channels,
    int width,
    _Tap row,
    _Tap column,
    List<double> sums,
  ) {
    for (int i = 0; i < row.indices.length; i++) {
      final int offset = row.indices[i] * width;
      for (int j = 0; j < column.indices.length; j++) {
        final double weight = row.weights[i] * column.weights[j];
        final int index = offset + column.indices[j];
        for (int channel = 0; channel < 4; channel++) {
          sums[channel] += channels[channel][index] * weight;
        }
      }
    }
  }

  static void _store(Pixel pixel, List<double> sums) {
    final num max = pixel.maxChannelValue;
    final double alpha = sums[3];
    final double divisor = alpha == 0 ? 1 : alpha;
    pixel
      ..r = (sums[0] / divisor * max).round().clamp(0, max)
      ..g = (sums[1] / divisor * max).round().clamp(0, max)
      ..b = (sums[2] / divisor * max).round().clamp(0, max)
      ..a = (alpha * max).round().clamp(0, max);
  }

  static String _resolve(String projectDir, String path) {
    return File(path).isAbsolute ? path : '$projectDir/$path';
  }
}

/// Source indices and normalised weights that cover one output pixel.
final class _Tap {
  final List<int> indices;
  final List<double> weights;

  const _Tap(this.indices, this.weights);

  factory _Tap.cover(double start, double end) {
    final List<int> indices = [];
    final List<double> weights = [];
    for (int index = start.floor(); index < end.ceil(); index++) {
      final double overlap =
          math.min(end, index + 1.0) - math.max(start, index.toDouble());
      indices.add(index);
      weights.add(overlap / (end - start));
    }
    return _Tap(indices, weights);
  }
}
