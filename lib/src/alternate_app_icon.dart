import 'package:alternate_app_icon/src/alternate_app_icon_exception.dart';
import 'package:alternate_app_icon/src/alternate_app_icon_failure.dart';
import 'package:flutter/services.dart';

/// Reads and changes the launcher icon of the app.
///
/// An icon is named by the same string on Android and iOS. The `null` name
/// is the primary icon. Every method throws [AlternateAppIconException] when
/// the platform fails. Each method other than [isSupported] throws it with
/// [AlternateAppIconFailure.unsupported] on a platform without the plugin.
///
/// {@category Icons}
abstract final class AlternateAppIcon {
  static const MethodChannel _channel = MethodChannel('alternate_app_icon');

  /// Returns `true` when the device and the app setup can change the icon.
  ///
  /// Returns `false` on a platform without the plugin.
  static Future<bool> isSupported() async {
    try {
      final bool? isSupported = await _channel.invokeMethod<bool>(
        'isSupported',
      );

      return isSupported ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error) {
      throw _exceptionOf(error);
    }
  }

  /// Returns the name of the current icon, or `null` for the primary icon.
  static Future<String?> currentIcon() {
    return _guard(() => _channel.invokeMethod<String>('currentIcon'));
  }

  /// Changes the icon to [name], or to the primary icon when [name] is `null`.
  ///
  /// Throws [AlternateAppIconException] with
  /// [AlternateAppIconFailure.unsupported] when the device or the app setup
  /// cannot change the icon, and with [AlternateAppIconFailure.unknownIcon]
  /// when [name] is not an alternate icon of the app.
  static Future<void> setIcon(String? name) {
    return _guard(
      () => _channel.invokeMethod<void>('setIcon', <String, Object?>{
        'name': name,
      }),
    );
  }

  /// Returns the names of the alternate icons, without the primary icon.
  static Future<List<String>> availableIcons() async {
    final List<String>? icons = await _guard(
      () => _channel.invokeListMethod<String>('availableIcons'),
    );

    return icons ?? const <String>[];
  }

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on MissingPluginException catch (error) {
      throw AlternateAppIconException(
        AlternateAppIconFailure.unsupported,
        message: error.message,
      );
    } on PlatformException catch (error) {
      throw _exceptionOf(error);
    }
  }

  static AlternateAppIconException _exceptionOf(PlatformException error) {
    return AlternateAppIconException(
      _failureOf(error.code),
      message: error.message,
    );
  }

  static AlternateAppIconFailure _failureOf(String code) {
    return switch (code) {
      'unsupported' => AlternateAppIconFailure.unsupported,
      'unknown_icon' => AlternateAppIconFailure.unknownIcon,
      _ => AlternateAppIconFailure.platform,
    };
  }
}
