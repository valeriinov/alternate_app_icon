/// A solid colour from a `#RRGGBB` text.
final class RgbColor {
  /// Red channel, 0 to 255.
  final int red;

  /// Green channel, 0 to 255.
  final int green;

  /// Blue channel, 0 to 255.
  final int blue;

  /// Creates a colour from its three channels.
  const RgbColor(this.red, this.green, this.blue);

  /// Parses `#RRGGBB`.
  ///
  /// Returns `null` when [text] has a different shape.
  static RgbColor? tryParse(String text) {
    if (!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(text)) {
      return null;
    }
    return RgbColor(
      int.parse(text.substring(1, 3), radix: 16),
      int.parse(text.substring(3, 5), radix: 16),
      int.parse(text.substring(5, 7), radix: 16),
    );
  }
}
