import 'package:alternate_app_icon/src/generator/constants.dart';
import 'package:alternate_app_icon/src/generator/generator_config.dart';
import 'package:alternate_app_icon/src/generator/icon_names.dart';
import 'package:alternate_app_icon/src/generator/source_images.dart';
import 'package:image/image.dart';

typedef _LayerBuilder = Image Function(int canvas, int pad);

/// Builds the mipmap files of one alternate Android icon.
final class AndroidResources {
  /// Project root.
  final String projectDir;

  /// Creates a builder that reads inputs relative to [projectDir].
  const AndroidResources(this.projectDir);

  /// Returns the PNG and XML bytes of [icon] by path from the project root.
  ///
  /// The builder scales the two adaptive layers to `108 - 2 * inset` dp.
  /// Then it
  /// pads them to the 108 dp canvas. The foreground gets transparent padding.
  /// A PNG background gets its pad colour. A colour background fills the full
  /// layer. The PNG for API 25 and older comes from [flattenedIos].
  Map<String, List<int>> build(IconSettings icon, Image flattenedIos) {
    final String mipmap = IconNames.mipmapName(icon.name);
    final Image foreground = SourceImages.load(
      projectDir,
      icon.foregroundPath,
      '${icon.name}.android.foreground',
    );
    final _LayerBuilder backgroundLayer = _backgroundLayer(icon);
    final Map<String, List<int>> files = {};
    for (final ({String name, double scale}) density
        in GeneratorConstants.densities) {
      final String dir =
          '${GeneratorConstants.androidResPath}/mipmap-${density.name}';
      final int canvas = _px(
        GeneratorConstants.adaptiveCanvasDp,
        density.scale,
      );
      final int pad = _px(icon.inset, density.scale);
      files['$dir/${mipmap}_foreground.png'] = encodePng(
        _layer(foreground, canvas, pad, null),
      );
      files['$dir/${mipmap}_background.png'] = encodePng(
        backgroundLayer(canvas, pad),
      );
      final int legacy = _px(GeneratorConstants.legacyIconDp, density.scale);
      files['$dir/$mipmap.png'] = encodePng(
        copyResize(
          flattenedIos,
          width: legacy,
          height: legacy,
          interpolation: Interpolation.cubic,
        ),
      );
    }
    final String adaptiveDir =
        '${GeneratorConstants.androidResPath}/mipmap-anydpi-v26';
    files['$adaptiveDir/$mipmap.xml'] = _adaptiveXml(mipmap).codeUnits;
    return files;
  }

  _LayerBuilder _backgroundLayer(IconSettings icon) {
    switch (icon.background) {
      case ColorBackground(:final RgbColor color):
        return (canvas, pad) => _solid(canvas, color);
      case ImageBackground(:final String path, :final RgbColor padColor):
        final Image art = SourceImages.load(
          projectDir,
          path,
          '${icon.name}.android.background',
        );
        return (canvas, pad) => _layer(art, canvas, pad, padColor);
    }
  }

  Image _layer(Image art, int canvas, int pad, RgbColor? padColor) {
    final Image layer = padColor == null
        ? Image(width: canvas, height: canvas, numChannels: 4)
        : _solid(canvas, padColor);
    final int inner = canvas - 2 * pad;
    final Image scaled = copyResize(
      art,
      width: inner,
      height: inner,
      interpolation: Interpolation.cubic,
    );
    return compositeImage(
      layer,
      scaled,
      dstX: pad,
      dstY: pad,
      blend: padColor == null ? BlendMode.direct : BlendMode.alpha,
    );
  }

  Image _solid(int size, RgbColor color) {
    final Image image = Image(width: size, height: size, numChannels: 4);
    return fill(
      image,
      color: ColorRgba8(color.red, color.green, color.blue, 255),
    );
  }

  int _px(num dp, double scale) => (dp * scale).round();

  String _adaptiveXml(String mipmap) {
    return '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@mipmap/${mipmap}_background" />\n'
        '    <foreground android:drawable="@mipmap/${mipmap}_foreground" />\n'
        '</adaptive-icon>\n';
  }
}
