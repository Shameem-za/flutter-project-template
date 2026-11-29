import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/token_storage.dart';
import 'auth_events.dart';

enum SessionStatus { authenticated, unauthenticated }

/// Single source of truth for "is the user signed in", and the value the
/// router redirects on.
///
/// It seeds itself from whether a token is on disk, and flips to
/// [SessionStatus.unauthenticated] on its own when the network layer reports an
/// unrecoverable session through [AuthEvents].
class SessionController extends Notifier<SessionStatus> {
  @override
  SessionStatus build() {
    final sub = ref.watch(authEventsProvider).onSessionExpired.listen((_) {
      state = SessionStatus.unauthenticated;
    });
    ref.onDispose(sub.cancel);

    return ref.read(tokenStorageProvider).hasSession
        ? SessionStatus.authenticated
        : SessionStatus.unauthenticated;
  }

  /// Call once login has stored fresh tokens.
  void begin() => state = SessionStatus.authenticated;

  /// Explicit sign-out: clears tokens and flips state.
  Future<void> end() async {
    await ref.read(tokenStorageProvider).clear();
    state = SessionStatus.unauthenticated;
  }
}

final sessionControllerProvider =
    NotifierProvider<SessionController, SessionStatus>(SessionController.new);
