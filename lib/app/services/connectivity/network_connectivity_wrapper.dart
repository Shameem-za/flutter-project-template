import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/widgets/error_retry.dart';
import 'connectivity_service.dart';

/// Wrap a subtree (in `main.dart` it wraps the whole app) to swap in a
/// full-screen offline page whenever the device loses internet.
///
/// While the first check is in flight, or if the check itself errors, the
/// wrapped [child] is shown — never block the UI on connectivity.
class NetworkConnectivityWrapper extends ConsumerWidget {
  const NetworkConnectivityWrapper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(networkStatusProvider);

    final offline = status.maybeWhen(
      data: (value) => value == NetworkStatus.offline,
      orElse: () => false,
    );
    if (!offline) return child;

    return Scaffold(
      body: ErrorRetry(
        icon: Icons.wifi_off_rounded,
        message: "You're offline. Check your connection and try again.",
        onRetry: () => ref.invalidate(networkStatusProvider),
      ),
    );
  }
}
