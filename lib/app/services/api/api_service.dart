import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_environment.dart';
import '../../constants/endpoints.dart';
import '../auth/auth_events.dart';
import 'api_config.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/logging_interceptor.dart';
import 'token_storage.dart';

/// App-wide network entry point. Read it with `ref.read(apiProvider)`.
final apiProvider = Provider<Api>((ref) {
  final api = Api(
    config: ApiConfig(
      baseUrl: AppEnvironment.apiBaseUrl,
      refreshEndpoint: Endpoints.refresh,
    ),
    tokens: ref.read(tokenStorageProvider),
    onAuthFailure: (message) =>
        ref.read(authEventsProvider).notifySessionExpired(message),
  );
  ref.onDispose(api.dispose);
  return api;
});

/// Owns the configured [Dio] clients.
///
/// Two flavors, chosen by whether the endpoint needs a signed-in user:
///
///  * [public] — **no** `Authorization` header. Login, OTP, token refresh,
///    forgot-password, remote config… anything the backend serves without a
///    session.
///  * [authed] — attaches `Authorization: Bearer <access token>` to every
///    request (via [AuthInterceptor]) and, on 401, transparently refreshes the
///    token and replays the request (via [ErrorInterceptor]).
///
/// A third client ([_refreshClient]) has **no** interceptors and is used only
/// by [ErrorInterceptor] to perform the refresh call without recursing.
class Api {
  Api({
    required this.config,
    this._tokens = const TokenStorage(),
    void Function(String message)? onAuthFailure,
    HttpClientAdapter? httpClientAdapter,
  }) : _onAuthFailure = onAuthFailure ?? _noop,
       _adapterOverride = httpClientAdapter {
    _refreshClient = _newClient();
    public = _build(auth: false);
    authed = _build(auth: true);
  }

  static void _noop(String _) {}

  final ApiConfig config;
  final TokenStorage _tokens;
  final void Function(String message) _onAuthFailure;

  /// Test seam: when set, every underlying [Dio] uses this transport instead of
  /// the real HTTP client.
  final HttpClientAdapter? _adapterOverride;

  /// Unauthenticated client — no `Authorization` header.
  late final Dio public;

  /// Authenticated client — bearer token + transparent refresh on 401.
  late final Dio authed;

  /// Bare client used only for the token-refresh call.
  late final Dio _refreshClient;

  BaseOptions _baseOptions() => BaseOptions(
    baseUrl: config.baseUrl,
    connectTimeout: config.connectTimeout,
    receiveTimeout: config.receiveTimeout,
    sendTimeout: config.sendTimeout,
    headers: {
      Headers.acceptHeader: Headers.jsonContentType,
      Headers.contentTypeHeader: Headers.jsonContentType,
    },
  );

  Dio _newClient() {
    final dio = Dio(_baseOptions());
    if (_adapterOverride != null) dio.httpClientAdapter = _adapterOverride;
    return dio;
  }

  Dio _build({required bool auth}) {
    final dio = _newClient();

    // Order matters: log the raw request first, then attach auth, then handle
    // errors last (so logging sees the untransformed DioException).
    dio.interceptors.add(LoggingInterceptor());
    if (auth) dio.interceptors.add(AuthInterceptor(_tokens));
    dio.interceptors.add(
      ErrorInterceptor(
        client: dio,
        refreshClient: _refreshClient,
        config: config,
        tokens: _tokens,
        onAuthFailure: _onAuthFailure,
      ),
    );

    return dio;
  }

  void dispose() {
    public.close(force: true);
    authed.close(force: true);
    _refreshClient.close(force: true);
  }
}
