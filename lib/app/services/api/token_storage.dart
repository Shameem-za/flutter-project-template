import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/storage_keys.dart';
import '../local_storage/local_storage_service.dart';

/// The one place the app reads and writes auth tokens.
///
/// Keeps the interceptors (and login/logout code) from touching
/// [StorageKeys] / [LocalStorage] directly, so the persistence details can
/// change in a single spot.
class TokenStorage {
  const TokenStorage();

  String? get accessToken => LocalStorage.getString(StorageKeys.accessToken);

  String? get refreshToken => LocalStorage.getString(StorageKeys.refreshToken);

  bool get hasSession => (accessToken ?? '').isNotEmpty;

  /// Persists a new access token (and refresh token when the server rotated
  /// it — pass `null` to keep the current one).
  Future<void> save({required String accessToken, String? refreshToken}) async {
    await LocalStorage.setString(StorageKeys.accessToken, accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await LocalStorage.setString(StorageKeys.refreshToken, refreshToken);
    }
    await LocalStorage.setBool(StorageKeys.isLoggedIn, true);
  }

  /// Wipes the session. Called on logout and when a token refresh fails.
  Future<void> clear() async {
    await LocalStorage.remove(StorageKeys.accessToken);
    await LocalStorage.remove(StorageKeys.refreshToken);
    await LocalStorage.setBool(StorageKeys.isLoggedIn, false);
  }
}

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => const TokenStorage(),
);
