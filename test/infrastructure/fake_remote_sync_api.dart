import 'package:cricket_scorer/infrastructure/sync/remote_sync_api.dart';

/// Configurable fake backend for sync-engine tests. Models a server that
/// deduplicates by `client_event_id` (so retries are idempotent).
class FakeRemoteSyncApi implements RemoteSyncApi {
  FakeRemoteSyncApi();

  /// Every client_event_id the "server" has durably stored.
  final Set<String> serverStored = {};

  /// Each batch received, for inspection.
  final List<List<SyncEventDto>> batches = [];

  int callCount = 0;

  /// Throw a transient (retryable) error while `callCount <= throwTransientUntil`.
  int throwTransientUntil = 0;

  /// If true, when throwing transiently still record the ids server-side first
  /// (simulates a lost acknowledgement).
  bool storeBeforeTransientThrow = false;

  /// Permanently reject these ids (mapped to reason) instead of accepting them.
  Map<String, String> rejectIds = {};

  /// If set, throw a permanent exception for the whole batch.
  String? permanentError;

  @override
  Future<RemoteSyncResult> pushEvents(List<SyncEventDto> events) async {
    callCount++;
    batches.add(events);

    if (permanentError != null) {
      throw RemoteSyncPermanentException(permanentError!);
    }

    if (callCount <= throwTransientUntil) {
      if (storeBeforeTransientThrow) {
        for (final e in events) {
          serverStored.add(e.clientEventId);
        }
      }
      throw Exception('network down');
    }

    final accepted = <String>{};
    final rejected = <String, String>{};
    for (final e in events) {
      final reason = rejectIds[e.clientEventId];
      if (reason != null) {
        rejected[e.clientEventId] = reason;
      } else {
        serverStored.add(e.clientEventId);
        accepted.add(e.clientEventId);
      }
    }
    return RemoteSyncResult(
      acceptedClientEventIds: accepted,
      rejected: rejected,
    );
  }
}
