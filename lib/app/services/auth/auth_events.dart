import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A one-way channel for signals the network layer raises about the session.
///
/// The network layer never navigates or shows UI itself. When a token refresh
/// fails, `ErrorInterceptor` calls [notifySessionExpired]; the app (typically
/// the router) listens on [onSessionExpired] and reacts — clear state, show a
/// message, route to login.
class AuthEvents {
  final _sessionExpired = StreamController<String>.broadcast();

  /// Emits a user-facing message each time the session becomes invalid.
  Stream<String> get onSessionExpired => _sessionExpired.stream;

  void notifySessionExpired(String message) => _sessionExpired.add(message);

  void dispose() => _sessionExpired.close();
}

final authEventsProvider = Provider<AuthEvents>((ref) {
  final events = AuthEvents();
  ref.onDispose(events.dispose);
  return events;
});

/// Convenience for `ref.listen(sessionExpiredProvider, (_, next) { ... })`.
final sessionExpiredProvider = StreamProvider<String>(
  (ref) => ref.watch(authEventsProvider).onSessionExpired,
);
