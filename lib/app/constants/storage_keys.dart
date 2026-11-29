/// Every key the app persists via [LocalStorage] lives here, so there is a
/// single place to audit what is written to the device.
class StorageKeys {
  StorageKeys._();

  /// Short-lived bearer token sent on every `authed` request.
  static const String accessToken = 'access_token';

  /// Long-lived token exchanged for a new [accessToken] when it expires.
  static const String refreshToken = 'refresh_token';

  /// Whether a session is currently active.
  static const String isLoggedIn = 'is_logged_in';

  /// Persisted `ThemeMode.name` (`light` / `dark` / `system`).
  static const String themeMode = 'theme_mode';
}
