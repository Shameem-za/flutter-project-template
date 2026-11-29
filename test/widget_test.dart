// Boots the app and checks the router's auth gate.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_template/app/services/api/token_storage.dart';
import 'package:flutter_template/app/services/auth/auth_events.dart';
import 'package:flutter_template/app/services/connectivity/connectivity_service.dart';
import 'package:flutter_template/app/services/local_storage/local_storage_service.dart';
import 'package:flutter_template/main.dart';

/// The app under test with the connectivity check stubbed to `online` (the
/// real one calls the `connectivity_plus` platform channel).
Widget _app() => ProviderScope(
  overrides: [
    networkStatusProvider.overrideWith(
      (ref) => Stream.value(NetworkStatus.online),
    ),
  ],
  child: const App(),
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
  });

  testWidgets('no token → lands on the login screen', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('stored token → lands on home', (tester) async {
    await const TokenStorage().save(accessToken: 'a', refreshToken: 'r');

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text("You're signed in."), findsOneWidget);
  });

  testWidgets('sign out → back to login with the session cleared', (
    tester,
  ) async {
    await const TokenStorage().save(accessToken: 'a', refreshToken: 'r');

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    expect(const TokenStorage().hasSession, isFalse);
  });

  testWidgets('expired session → back to login with a message', (tester) async {
    await const TokenStorage().save(accessToken: 'a', refreshToken: 'r');

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text("You're signed in."), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(App)),
    );
    container.read(authEventsProvider).notifySessionExpired('Session expired.');
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Session expired.'), findsOneWidget);
  });
}
