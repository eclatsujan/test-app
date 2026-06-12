import 'package:connectivity_plus/connectivity_plus.dart';

/// Thin wrapper over `connectivity_plus` that exposes a simple online/offline
/// boolean stream. Used to wake the [SyncEngine] when the network returns.
///
/// Note: connectivity only reports *interface* availability, not real internet
/// reachability — the sync engine still treats failed pushes as retryable, so a
/// false "online" signal at worst causes one extra attempt.
class ConnectivityMonitor {
  ConnectivityMonitor({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Stream<bool> get onlineChanges =>
      _connectivity.onConnectivityChanged.map(_isOnline);

  Future<bool> isOnline() async =>
      _isOnline(await _connectivity.checkConnectivity());

  bool _isOnline(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);
}
