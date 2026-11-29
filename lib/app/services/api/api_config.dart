import 'package:dio/dio.dart';

/// New tokens returned by the refresh endpoint.
class RefreshedTokens {
  const RefreshedTokens({required this.accessToken, this.refreshToken});

  final String accessToken;

  /// `null` when the server did not rotate the refresh token.
  final String? refreshToken;
}

/// Everything about talking to *this* backend that the network layer needs but
/// shouldn't hard-code: the base URL and the shape of the token-refresh call.
///
/// The defaults assume `POST {refresh: "<token>"} -> {access, refresh}`, either
/// bare (SimpleJWT) or inside the backend's `data` envelope.
/// Override the two closures for anything else.
class ApiConfig {
  const ApiConfig({
    required this.baseUrl,
    this.refreshEndpoint = '/auth/refresh/',
    this.buildRefreshBody = _defaultRefreshBody,
    this.parseRefreshResponse = _defaultParseRefreshResponse,
    this.connectTimeout = const Duration(seconds: 20),
    this.receiveTimeout = const Duration(seconds: 20),
    this.sendTimeout = const Duration(seconds: 20),
    this.maxRefreshAttempts = 3,
    this.refreshRetryBackoff = const Duration(milliseconds: 400),
    this.refreshCooldown = const Duration(seconds: 15),
  });

  final String baseUrl;

  /// Path (relative to [baseUrl]) of the token-refresh endpoint.
  final String refreshEndpoint;

  /// Builds the request body sent to [refreshEndpoint].
  final Object Function(String refreshToken) buildRefreshBody;

  /// Extracts the new tokens from the refresh response, or returns `null`
  /// when the response doesn't contain a usable access token.
  final RefreshedTokens? Function(Response<dynamic> response)
  parseRefreshResponse;

  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;

  /// How many times a single refresh is retried on a transient (network)
  /// failure before giving up.
  final int maxRefreshAttempts;

  /// Base delay between refresh retries; multiplied by the attempt number.
  final Duration refreshRetryBackoff;

  /// After a successful refresh, further 401s within this window reuse the
  /// just-fetched token instead of hammering the refresh endpoint.
  final Duration refreshCooldown;
}

Object _defaultRefreshBody(String refreshToken) => {'refresh': refreshToken};

RefreshedTokens? _defaultParseRefreshResponse(Response<dynamic> response) {
  final body = response.data;
  if (body is! Map) return null;

  // The backend wraps payloads as `{success, message, data, errors, meta}`;
  // fall back to the top level for bare SimpleJWT responses.
  final data = body['data'] is Map ? body['data'] as Map : body;

  final access = data['access'] ?? data['access_token'];
  if (access is! String || access.isEmpty) return null;

  final refresh = data['refresh'] ?? data['refresh_token'];
  return RefreshedTokens(
    accessToken: access,
    refreshToken: refresh is String && refresh.isNotEmpty ? refresh : null,
  );
}
