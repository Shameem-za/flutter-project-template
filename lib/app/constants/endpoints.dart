import '../config/app_environment.dart';

/// API paths, kept **relative** — Dio's `baseUrl` (from [AppEnvironment]) is
/// prepended automatically. One place to see every route the app calls.
class Endpoints {
  Endpoints._();

  static String get baseUrl => AppEnvironment.apiBaseUrl;

  // --- Auth ---
  /// POST `{refresh}` for a new access token; used by `ErrorInterceptor` on a
  /// 401. Match it to the backend before the first authed call.
  static const String refresh = '/auth/refresh/';
}
