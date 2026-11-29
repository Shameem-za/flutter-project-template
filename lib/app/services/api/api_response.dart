import 'package:dio/dio.dart';

import '../../models/paged.dart';
import 'exceptions/api_exceptions.dart';

/// Hands the `data` of the backend's `{success, message, data, errors, meta}`
/// envelope to [read], e.g.
///
/// ```dart
/// final user = parseData(
///   response,
///   (data) => User.fromJson(data as Map<String, dynamic>),
/// );
/// ```
///
/// A missing envelope, `success: false`, or a [read] that throws on a
/// malformed payload becomes a [ResponseFromServerException] with a
/// user-facing message, instead of a raw `TypeError` reaching the UI.
T parseData<T>(Response<dynamic> response, T Function(Object? data) read) {
  final body = response.data;
  if (body is Map && body['success'] != false) {
    try {
      return read(body['data']);
    } catch (_) {
      // Falls through to the typed error below.
    }
  }
  throw ResponseFromServerException(
    requestOptions: response.requestOptions,
    error: 'Unexpected response from the server. Please try again.',
  );
}

/// Reads one page of a list endpoint: `data` holds the items, each parsed
/// with [fromJson], and `meta` the paging details ([PageMeta] defaults when
/// the backend leaves it out).
Paged<T> parsePaged<T>(
  Response<dynamic> response,
  T Function(Map<String, dynamic> json) fromJson,
) {
  final body = response.data;
  final meta = body is Map ? body['meta'] : null;
  return parseData(
    response,
    (data) => Paged(
      items: [
        for (final json in data as List) fromJson(json as Map<String, dynamic>),
      ],
      meta: meta == null
          ? const PageMeta()
          : PageMeta.fromJson(meta as Map<String, dynamic>),
    ),
  );
}
