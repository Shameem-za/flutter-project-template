import 'package:flutter/foundation.dart';

enum AppFlavor { staging, production }

/// Resolves the build flavor and every value that varies by it.
///
/// Choose a flavor at build/run time:
///
/// ```
/// flutter run --dart-define=APP_ENV=production
/// flutter build apk --flavor production   # sets FLUTTER_APP_FLAVOR
/// ```
///
/// With neither set, release builds default to [AppFlavor.production] and
/// everything else to [AppFlavor.staging].
class AppEnvironment {
  AppEnvironment._();

  static const String _envName = String.fromEnvironment('APP_ENV');
  static const String _flavorName = String.fromEnvironment(
    'FLUTTER_APP_FLAVOR',
  );

  static final AppFlavor flavor = _resolve();

  static AppFlavor _resolve() {
    final selected = _envName.isNotEmpty ? _envName : _flavorName;
    switch (selected) {
      case 'production':
        return AppFlavor.production;
      case 'staging':
        return AppFlavor.staging;
      case '':
        return kReleaseMode ? AppFlavor.production : AppFlavor.staging;
      default:
        throw StateError(
          'Unknown APP_ENV / flavor "$selected" (expected "staging" or '
          '"production").',
        );
    }
  }

  static bool get isProduction => flavor == AppFlavor.production;

  static String get name => flavor.name;

  static String get apiBaseUrl {
    switch (flavor) {
      case AppFlavor.staging:
        // TODO: replace with this project's staging API host.
        return 'https://staging.example.com/api/v1';
      case AppFlavor.production:
        // TODO: replace with this project's production API host.
        return 'https://api.example.com/api/v1';
    }
  }
}
