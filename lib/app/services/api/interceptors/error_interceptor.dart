import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:synchronized/synchronized.dart';

import '../api_config.dart';
import '../exceptions/api_exceptions.dart';
import '../token_storage.dart';

/// Turns raw [DioException]s into the typed exceptions in `api_exceptions.dart`
/// and, for the `authed` client, recovers from an expired access token:
///
///  1. An `authed` request comes back 401.
///  2. Refresh the access token via [_refreshClient] (a bare Dio with no
///     interceptors, so this call can't recurse). Concurrent 401s share a
///     single refresh via [_refreshLock] + a short cooldown.
///  3. On success, replay the original request once with the new token.
///  4. On failure, wipe the session and fire `onAuthFailure` (wired to
///     `AuthEvents` by `Api`) — the interceptor never navigates itself.
class ErrorInterceptor extends Interceptor {
  ErrorInterceptor({
    required this._client,
    required this._refreshClient,
    required this._config,
    required this._tokens,
    required this._onAuthFailure,
  });

  final Dio _client;
  final Dio _refreshClient;
  final ApiConfig _config;
  final TokenStorage _tokens;

  /// Called (once) when the session can't be recovered. Never navigates here.
  final void Function(String message) _onAuthFailure;

  final Lock _refreshLock = Lock();
  DateTime? _lastRefreshAt;
  bool _lastRefreshSucceeded = false;
  bool _authFailureNotified = false;

  static const String _retriedKey = 'api.retried';
  static const String _sessionExpiredMessage =
      'Your session has expired. Please sign in again.';

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (!_isRecoverableAuthError(err)) {
      handler.reject(_map(err));
      return;
    }

    // Already replayed once with a fresh token and still 401 → the session is
    // genuinely dead, don't loop.
    if (err.requestOptions.extra[_retriedKey] == true) {
      await _failSession();
      handler.reject(
        UnauthorizedException(
          requestOptions: err.requestOptions,
          error: _sessionExpiredMessage,
        ),
      );
      return;
    }

    final refreshed = await _refreshAccessToken();
    if (!refreshed) {
      handler.reject(
        UnauthorizedException(
          requestOptions: err.requestOptions,
          error: _sessionExpiredMessage,
        ),
      );
      return;
    }

    await _replay(err, handler);
  }

  bool _isRecoverableAuthError(DioException err) {
    return err.response?.statusCode == 401 &&
        err.requestOptions.headers.containsKey('Authorization') &&
        !_isRefreshCall(err.requestOptions);
  }

  bool _isRefreshCall(RequestOptions options) {
    return options.path == _config.refreshEndpoint ||
        options.uri.path.endsWith(_config.refreshEndpoint);
  }

  /// Refreshes the access token at most once for a burst of 401s.
  Future<bool> _refreshAccessToken() {
    return _refreshLock.synchronized(() async {
      final last = _lastRefreshAt;
      if (_lastRefreshSucceeded &&
          last != null &&
          DateTime.now().difference(last) < _config.refreshCooldown) {
        return true;
      }

      _lastRefreshAt = DateTime.now();
      final ok = await _performRefresh();
      _lastRefreshSucceeded = ok;

      if (ok) {
        _authFailureNotified = false;
      } else {
        await _failSession();
      }
      return ok;
    });
  }

  Future<bool> _performRefresh() async {
    if ((_tokens.refreshToken ?? '').isEmpty) return false;

    for (var attempt = 1; attempt <= _config.maxRefreshAttempts; attempt++) {
      if (attempt > 1) {
        await Future<void>.delayed(_config.refreshRetryBackoff * attempt);
      }
      final outcome = await _callRefreshEndpoint();
      if (outcome == _RefreshOutcome.success) return true;
      if (outcome == _RefreshOutcome.rejected) return false;
      // transient → try again
    }
    return false;
  }

  Future<_RefreshOutcome> _callRefreshEndpoint() async {
    final refreshToken = _tokens.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      return _RefreshOutcome.rejected;
    }

    try {
      final response = await _refreshClient.post<dynamic>(
        _config.refreshEndpoint,
        data: _config.buildRefreshBody(refreshToken),
      );

      final tokens = _config.parseRefreshResponse(response);
      if (tokens == null || tokens.accessToken.isEmpty) {
        return _RefreshOutcome.rejected;
      }

      await _tokens.save(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
      return _RefreshOutcome.success;
    } on DioException catch (e) {
      final status = e.response?.statusCode ?? 0;
      final tokenRejected = status == 400 || status == 401 || status == 403;
      return tokenRejected
          ? _RefreshOutcome.rejected
          : _RefreshOutcome.transient;
    } catch (_) {
      return _RefreshOutcome.transient;
    }
  }

  /// Replays the failed request exactly once with the refreshed token.
  Future<void> _replay(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final original = err.requestOptions;
    original.extra[_retriedKey] = true;

    final data = original.data;
    // A consumed FormData stream can't be re-sent as-is.
    final replayOptions = data is FormData
        ? original.copyWith(data: data.clone())
        : original;

    try {
      final response = await _client.fetch<dynamic>(replayOptions);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.reject(e);
    } catch (e) {
      handler.reject(
        UnknownErrorException(requestOptions: original, error: e.toString()),
      );
    }
  }

  Future<void> _failSession() async {
    await _tokens.clear();
    if (!_authFailureNotified) {
      _authFailureNotified = true;
      _onAuthFailure(_sessionExpiredMessage);
    }
  }

  // --- DioException -> typed exception -------------------------------------

  DioException _map(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return DeadlineExceededException(requestOptions: err.requestOptions);

      case DioExceptionType.badCertificate:
        return BadCertificateException(
          requestOptions: err.requestOptions,
          error: err.error,
        );

      case DioExceptionType.connectionError:
        return NoInternetConnectionException(
          requestOptions: err.requestOptions,
        );

      case DioExceptionType.cancel:
        return RequestCancelledException(requestOptions: err.requestOptions);

      case DioExceptionType.badResponse:
        return _mapStatusCode(err);

      case DioExceptionType.unknown:
        if (err.error is SocketException) {
          return NoInternetConnectionException(
            requestOptions: err.requestOptions,
          );
        }
        if (err.error is HandshakeException) {
          return BadCertificateException(
            requestOptions: err.requestOptions,
            error: err.error,
          );
        }
        return UnknownErrorException(
          requestOptions: err.requestOptions,
          error: err.error?.toString() ?? 'An unknown error occurred.',
        );
    }
  }

  DioException _mapStatusCode(DioException err) {
    final status = err.response?.statusCode;
    final message = _messageFrom(err.response?.data);

    switch (status) {
      case 400:
        return BadRequestException(
          requestOptions: err.requestOptions,
          response: err.response,
          error: message,
        );
      case 401:
        return UnauthorizedException(
          requestOptions: err.requestOptions,
          error: message ?? 'Session expired. Please sign in again.',
        );
      case 403:
        return ForbiddenException(
          requestOptions: err.requestOptions,
          response: err.response,
          error: message,
        );
      case 404:
        return NotFoundException(
          requestOptions: err.requestOptions,
          response: err.response,
          error: message,
        );
      case 409:
        return ConflictException(
          requestOptions: err.requestOptions,
          response: err.response,
          error: message,
        );
      case 413:
        return TooLargeException(requestOptions: err.requestOptions);
      case 429:
        return TooManyRequestException(
          requestOptions: err.requestOptions,
          error: message,
        );
      case 500:
        return InternalServerErrorException(requestOptions: err.requestOptions);
      case 502:
      case 503:
        return ServiceUnavailableException(requestOptions: err.requestOptions);
      default:
        return ResponseFromServerException(
          requestOptions: err.requestOptions,
          error: message ?? 'Unexpected server error ($status).',
        );
    }
  }

  /// Pulls a human-readable message out of a JSON error body.
  ///
  /// The backend answers `{success, message, data, errors, meta}`, where
  /// `message` is generic ("Validation failed.") and `errors` maps each field
  /// to a string or a list of strings. The first field error is the specific
  /// one worth showing, so it wins over `message`. Non-JSON bodies (such as a
  /// proxy's HTML error page) yield `null` so the typed default is shown.
  String? _messageFrom(dynamic data) {
    if (data is! Map) return null;
    final fieldError = _firstFieldError(data['errors']);
    if (fieldError != null) return fieldError;
    final value = data['message'] ?? data['detail'] ?? data['error'];
    return value?.toString();
  }

  String? _firstFieldError(dynamic errors) {
    if (errors is String && errors.isNotEmpty) return errors;
    if (errors is List) {
      for (final error in errors) {
        final message = _firstFieldError(error);
        if (message != null) return message;
      }
    }
    if (errors is Map) {
      for (final error in errors.values) {
        final message = _firstFieldError(error);
        if (message != null) return message;
      }
    }
    return null;
  }
}

enum _RefreshOutcome { success, transient, rejected }
