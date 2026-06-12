/// A scoring event serialised for transport to the backend.
class SyncEventDto {
  const SyncEventDto({
    required this.clientEventId,
    required this.matchId,
    required this.sequence,
    required this.eventType,
    required this.payload,
    required this.createdAt,
  });

  final String clientEventId;
  final String matchId;
  final int sequence;
  final String eventType;

  /// JSON-encoded event payload.
  final String payload;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'client_event_id': clientEventId,
        'match_id': matchId,
        'sequence': sequence,
        'event_type': eventType,
        'payload': payload,
        'created_at': createdAt.toIso8601String(),
      };
}

/// Result of pushing a batch of events to the backend.
///
/// The backend must deduplicate by `client_event_id` and acknowledge every
/// event it has stored — including ones it had already seen on a previous
/// (lost-ack) attempt — so retries never create duplicates.
class RemoteSyncResult {
  const RemoteSyncResult({
    required this.acceptedClientEventIds,
    this.rejected = const {},
  });

  /// Events the server has durably stored (new + already-known).
  final Set<String> acceptedClientEventIds;

  /// Events the server permanently rejected, mapped to a reason. These are not
  /// retried (e.g. validation/permission failures).
  final Map<String, String> rejected;
}

/// Permanent (non-retryable) failure when pushing events, such as a permission
/// or validation error. Distinguished from transient network errors so the sync
/// engine can avoid pointless retries.
class RemoteSyncPermanentException implements Exception {
  RemoteSyncPermanentException(this.message);
  final String message;
  @override
  String toString() => 'RemoteSyncPermanentException: $message';
}

/// Abstraction over the backend sync endpoint (implemented later by a Supabase
/// edge function client). Kept as an interface so the sync engine is fully
/// testable with a fake.
abstract class RemoteSyncApi {
  /// Pushes a batch of events. Throws on transient/network errors (the batch
  /// will be retried); throws [RemoteSyncPermanentException] or returns a
  /// [RemoteSyncResult] with `rejected` entries for permanent failures.
  Future<RemoteSyncResult> pushEvents(List<SyncEventDto> events);
}
