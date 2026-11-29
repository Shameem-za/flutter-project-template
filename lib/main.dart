import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:the_responsive_builder/the_responsive_builder.dart';

import 'app/providers/theme_mode_provider.dart';
import 'app/router/app_router.dart';
import 'app/services/auth/auth_events.dart';
import 'app/services/connectivity/network_connectivity_wrapper.dart';
import 'app/services/local_storage/local_storage_service.dart';
import 'app/theme/app_theme.dart';
import 'src/widgets/alert.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalStorage.init();
  runApp(const ProviderScope(child: App()));
}

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The router (via SessionController) handles the *navigation* to /login on
    // session expiry; this just surfaces the reason to the user.
    ref.listen(sessionExpiredProvider, (_, next) {
      final message = next.valueOrNull;
      if (message != null) Alert.showError(message);
    });

    return MaterialApp.router(
      // TODO: set this project's app name.
      title: 'Flutter Template',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: scaffoldMessengerKey,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      // On a cold start Android can lay out the first frame at 0×0. `.dp`
      // reads static sizes that widgets don't depend on, so anything built
      // then keeps 0 for every `.dp` value until it happens to rebuild. Hold
      // the app back until the window has a real size.
      builder: (context, child) => LayoutBuilder(
        builder: (context, constraints) => constraints.biggest.isEmpty
            ? const SizedBox.shrink()
            : TheResponsiveBuilder(
                builder: (context, orientation, screenType) =>
                    NetworkConnectivityWrapper(
                      child: child ?? const SizedBox.shrink(),
                    ),
              ),
      ),
    );
  }
}
