import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:the_responsive_builder/the_responsive_builder.dart';

import '../../../../app/services/auth/session_controller.dart';
import '../../../../app/theme/app_sizes.dart';
import '../../../widgets/primary_button.dart';

/// Placeholder landing page for a signed-in user.
///
/// TODO: replace with this project's home. Sign out shows the session loop:
/// ending the session flips the router back to login.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: Padding(
              padding: EdgeInsets.all(24.dp),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("You're signed in."),
                  SizedBox(height: 16.dp),
                  PrimaryButton(
                    title: 'Sign out',
                    onPressed: () =>
                        ref.read(sessionControllerProvider.notifier).end(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
