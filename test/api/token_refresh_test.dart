import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_template/app/services/api/api_config.dart';
import 'package:flutter_template/app/services/api/api_service.dart';
import 'package:flutter_template/app/services/api/exceptions/api_exceptions.dart';
import 'package:flutter_template/app/services/api/token_storage.dart';
import 'package:flutter_template/app/services/local_storage/local_storage_service.dart';

/// A [Dio] transport that answers requests from a caller-supplied function and
/// records every call it saw.
class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this._route);

  final ResponseBody Function(RequestOptions options) _route;
  final List<String> calls = [];

  int callsTo(String path) => calls.where((c) => c.endsWith(path)).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add('${options.method} ${options.path}');
    return _route(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Map<String, dynamic> body, int status) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  const config = ApiConfig(
    baseUrl: 'https://example.test',
    refreshEndpoint: '/auth/refresh/',
  );
  const tokens = TokenStorage();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
  });

  test('401 → refresh → replay original request with the new token', () async {
    await tokens.save(accessToken: 'stale', refreshToken: 'refresh-1');

    var protectedCalls = 0;
    final adapter = _ScriptedAdapter((options) {
      if (options.path == '/auth/refresh/') {
        return _json({'access': 'fresh', 'refresh': 'refresh-2'}, 200);
      }
      protectedCalls++;
      return options.headers['Authorization'] == 'Bearer fresh'
          ? _json({'id': 42}, 200)
          : _json({'detail': 'token expired'}, 401);
    });

    final messages = <String>[];
    final api = Api(
      config: config,
      onAuthFailure: messages.add,
      httpClientAdapter: adapter,
    );
    addTearDown(api.dispose);

    final response = await api.authed.get<dynamic>('/me');

    expect(response.statusCode, 200);
    expect((response.data as Map)['id'], 42);
    expect(protectedCalls, 2, reason: 'failed once, retried once');
    expect(adapter.callsTo('/auth/refresh/'), 1);
    expect(tokens.accessToken, 'fresh');
    expect(tokens.refreshToken, 'refresh-2', reason: 'rotated refresh token');
    expect(messages, isEmpty);
  });

  test('a burst of concurrent 401s triggers exactly one refresh', () async {
    await tokens.save(accessToken: 'stale', refreshToken: 'refresh-1');

    final adapter = _ScriptedAdapter((options) {
      if (options.path == '/auth/refresh/') {
        return _json({'access': 'fresh'}, 200);
      }
      final ok = options.headers['Authorization'] == 'Bearer fresh';
      return _json(ok ? {'ok': true} : {'detail': 'expired'}, ok ? 200 : 401);
    });

    final api = Api(config: config, httpClientAdapter: adapter);
    addTearDown(api.dispose);

    final results = await Future.wait([
      api.authed.get<dynamic>('/a'),
      api.authed.get<dynamic>('/b'),
      api.authed.get<dynamic>('/c'),
    ]);

    expect(results.map((r) => r.statusCode), everyElement(200));
    expect(adapter.callsTo('/auth/refresh/'), 1);
  });

  test('failed refresh clears the session and signals auth failure', () async {
    await tokens.save(accessToken: 'stale', refreshToken: 'bad-refresh');

    final adapter = _ScriptedAdapter((options) {
      return _json({'detail': 'invalid'}, 401); // refresh + protected both 401
    });

    final messages = <String>[];
    final api = Api(
      config: config,
      onAuthFailure: messages.add,
      httpClientAdapter: adapter,
    );
    addTearDown(api.dispose);

    await expectLater(
      api.authed.get<dynamic>('/me'),
      throwsA(isA<UnauthorizedException>()),
    );

    expect(messages, hasLength(1));
    expect(tokens.accessToken, isNull);
    expect(tokens.hasSession, isFalse);
  });

  test('public client never refreshes on 401', () async {
    final adapter = _ScriptedAdapter(
      (options) => _json({'detail': 'nope'}, 401),
    );

    final api = Api(config: config, httpClientAdapter: adapter);
    addTearDown(api.dispose);

    await expectLater(
      api.public.post<dynamic>('/auth/login', data: {'email': 'a@b.c'}),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(adapter.callsTo('/auth/refresh/'), 0);
  });
}
