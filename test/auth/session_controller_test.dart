import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_template/app/services/api/token_storage.dart';
import 'package:flutter_template/app/services/auth/auth_events.dart';
import 'package:flutter_template/app/services/auth/session_controller.dart';
import 'package:flutter_template/app/services/local_storage/local_storage_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
  });

  test('seeds unauthenticated when no token is stored', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(sessionControllerProvider),
      SessionStatus.unauthenticated,
    );
  });

  test('seeds authenticated when a token is stored', () async {
    await const TokenStorage().save(accessToken: 'a', refreshToken: 'r');

    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(sessionControllerProvider),
      SessionStatus.authenticated,
    );
  });

  test('a session-expired event flips it to unauthenticated', () async {
    await const TokenStorage().save(accessToken: 'a', refreshToken: 'r');

    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      container.read(sessionControllerProvider),
      SessionStatus.authenticated,
    );

    container.read(authEventsProvider).notifySessionExpired('expired');
    await Future<void>.delayed(Duration.zero);

    expect(
      container.read(sessionControllerProvider),
      SessionStatus.unauthenticated,
    );
  });

  test('end() clears tokens and flips state', () async {
    await const TokenStorage().save(accessToken: 'a', refreshToken: 'r');

    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(sessionControllerProvider.notifier).end();

    expect(
      container.read(sessionControllerProvider),
      SessionStatus.unauthenticated,
    );
    expect(const TokenStorage().hasSession, isFalse);
  });
}
