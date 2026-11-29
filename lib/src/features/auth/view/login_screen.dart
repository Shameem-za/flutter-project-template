import 'package:flutter/material.dart';
import 'package:the_responsive_builder/the_responsive_builder.dart';

/// Placeholder sign-in page; the router sends every signed-out user here.
///
/// TODO: replace with this project's sign-in flow (feature folder:
/// `view/`, `view_model/`, `repo/`, `model/`). On success, save the tokens
/// with `tokenStorageProvider` and call
/// `sessionControllerProvider.notifier.begin()`; the router then moves on
/// to home by itself.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24.dp),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Sign in',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                SizedBox(height: 8.dp),
                const Text(
                  "Replace this page with the app's sign-in flow.",
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
