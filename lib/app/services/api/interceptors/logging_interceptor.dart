import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Compact request / response / error logger. No-op in release builds.
///
/// Kept deliberately small; swap in a prettier printer later if the boxed,
/// curl-style output is worth the extra code.
class LoggingInterceptor extends Interceptor {
  static const _name = 'API';
  static const _startKey = 'log_start_ms';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      options.extra[_startKey] = DateTime.now().millisecondsSinceEpoch;
      developer.log(
        '→ ${options.method} ${options.uri}'
        '${_body(options.data)}',
        name: _name,
      );
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      developer.log(
        '← ${response.statusCode} ${response.requestOptions.method} '
        '${response.requestOptions.uri}${_elapsed(response.requestOptions)}'
        '${_body(response.data)}',
        name: _name,
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      developer.log(
        '✗ ${err.response?.statusCode ?? err.type.name} '
        '${err.requestOptions.method} ${err.requestOptions.uri}'
        '${_elapsed(err.requestOptions)}'
        '${_body(err.response?.data)}',
        name: _name,
        error: err.error,
      );
    }
    handler.next(err);
  }

  /// Empty when there's no payload, so body-less calls stay on one line.
  String _body(Object? data) => data == null ? '' : '\n  body: $data';

  String _elapsed(RequestOptions options) {
    final start = options.extra[_startKey];
    if (start is! int) return '';
    return ' (${DateTime.now().millisecondsSinceEpoch - start} ms)';
  }
}
