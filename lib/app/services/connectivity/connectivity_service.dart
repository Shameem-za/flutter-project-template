import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum NetworkStatus { online, offline }

/// Wraps `connectivity_plus` and confirms it with a real DNS lookup — a
/// connected interface (captive portal, VPN dropping, "connected, no internet")
/// does not guarantee reachable internet.
class ConnectivityService {
  ConnectivityService([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  /// Current status, then a new value on every connectivity change.
  Stream<NetworkStatus> watch() async* {
    yield await currentStatus();
    await for (final results in _connectivity.onConnectivityChanged) {
      yield await _statusFor(results);
    }
  }

  Future<NetworkStatus> currentStatus() async =>
      _statusFor(await _connectivity.checkConnectivity());

  Future<NetworkStatus> _statusFor(List<ConnectivityResult> results) async {
    if (results.isEmpty || results.contains(ConnectivityResult.none)) {
      return NetworkStatus.offline;
    }
    return await _reachable() ? NetworkStatus.online : NetworkStatus.offline;
  }

  Future<bool> _reachable() async {
    try {
      final records = await InternetAddress.lookup(
        'one.one.one.one',
      ).timeout(const Duration(seconds: 4));
      return records.isNotEmpty && records.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    }
  }
}

final connectivityServiceProvider = Provider<ConnectivityService>(
  (ref) => ConnectivityService(),
);

/// Live `online` / `offline`. Watch it in widgets; `ref.invalidate` to re-check.
final networkStatusProvider = StreamProvider<NetworkStatus>(
  (ref) => ref.watch(connectivityServiceProvider).watch(),
);
