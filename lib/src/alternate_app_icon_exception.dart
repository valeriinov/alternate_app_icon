import 'package:alternate_app_icon/src/alternate_app_icon_failure.dart';

/// The error every [AlternateAppIcon] call throws.
///
/// {@category Errors}
final class AlternateAppIconException implements Exception {
  /// The reason of the failure.
  final AlternateAppIconFailure failure;

  /// The message of the platform, if it sent one.
  final String? message;

  /// Creates an exception with the [failure] reason and an optional
  /// platform [message].
  const AlternateAppIconException(this.failure, {this.message});

  @override
  String toString() {
    final String? message = this.message;
    if (message == null) {
      return 'AlternateAppIconException(${failure.name})';
    }

    return 'AlternateAppIconException(${failure.name}, $message)';
  }
}
