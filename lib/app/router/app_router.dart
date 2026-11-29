import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../src/features/auth/view/login_screen.dart';
import '../../src/features/home/view/home_screen.dart';
import '../services/auth/session_controller.dart';
import 'app_routes.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

/// The app router.
///
/// [redirect] is the whole auth gate: it reads [sessionControllerProvider] and
/// [refreshListenable] re-runs it whenever that status flips — including when
/// `ErrorInterceptor` gives up on a token refresh, which is what makes a failed
/// refresh land the user on the login screen.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) {
      final signedIn =
          ref.read(sessionControllerProvider) == SessionStatus.authenticated;
      final loc = state.matchedLocation;

      // Add any page a signed-out user may open (OTP, policies…) beside
      // login here.
      final isPublic = loc == Routes.login;

      if (!signedIn) return isPublic ? null : Routes.login;
      if (isPublic) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const HomeScreen(),
      ),
    ],
  );
});

/// Bridges [sessionControllerProvider] changes onto a [Listenable] so GoRouter
/// re-runs its redirect when the session status flips.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(
      sessionControllerProvider,
      (previous, next) => notifyListeners(),
    );
  }
}
