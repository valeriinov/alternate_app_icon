/// The reason an [AlternateAppIcon] call fails.
///
/// {@category Errors}
enum AlternateAppIconFailure {
  /// The device or the app setup cannot change the icon.
  ///
  /// iOS reports this when the system does not support alternate icons.
  /// Android reports this when the app manifest has no primary icon alias.
  /// A platform without the plugin reports this too.
  unsupported,

  /// The name is not an alternate icon of the app.
  unknownIcon,

  /// The platform failed to read or change the icon.
  platform,
}
