import 'package:dio/dio.dart';

import '../token_storage.dart';

/// Attaches `Authorization: Bearer <access token>` to every outgoing request.
///
/// Only added to the `authed` client in [Api]. When no token is stored the
/// request still goes out unauthenticated; the backend answers 401 and
/// `ErrorInterceptor` tries to refresh, then replays the request.
///
/// This interceptor intentionally does **not** navigate or clear state — that
/// is the app's decision, not the network layer's.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokens);

  final TokenStorage _tokens;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _tokens.accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }
}
