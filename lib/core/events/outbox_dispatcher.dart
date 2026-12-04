import 'dart:async';

import 'domain_event.dart';

/// A side-effect consumer of committed domain events (gamification,
/// character reactions, ...). Implementations MUST be idempotent: an event
/// can be delivered more than once after a crash or a partial failure, so
/// use `event.id` as a unique key in the consumer's own table.
abstract interface class EventConsumer {
  String get consumerId;
  bool accepts(String eventType);
  Future<void> handle(DomainEvent event);
}

abstract interface class OutboxStore {
  /// Unprocessed events with `attempts < maxAttempts`, oldest first,
  /// skipping [excludeIds] (events already attempted in this drain).
  Future<List<DomainEvent>> pending({
    required int limit,
    required int maxAttempts,
    Set<String> excludeIds = const {},
  });
  Future<void> markProcessed(String eventId, DateTime atUtc);
  Future<void> recordFailure(String eventId, String errorCode);
}

/// Delivers outbox events to consumers after the financial transaction has
/// committed. A consumer failure never rolls back ledger data (TDD §6.1/5);
/// the event stays pending and is retried on the next drain (e.g. startup).
///
/// No polling: call [drain] after a command commits and once at startup.
class OutboxDispatcher {
  OutboxDispatcher({
    required OutboxStore store,
    required List<EventConsumer> consumers,
    DateTime Function()? clock,
    this.batchSize = 50,
    this.maxAttempts = 5,
    void Function(String consumerId, String eventType, Object error)? onConsumerError,
    this.onDrainStart,
    this.onDrainEnd,
  })  : _store = store,
        _consumers = List.unmodifiable(consumers),
        _clock = clock ?? (() => DateTime.now().toUtc()),
        _onConsumerError = onConsumerError;

  final OutboxStore _store;
  final List<EventConsumer> _consumers;
  final DateTime Function() _clock;
  final int batchSize;
  final int maxAttempts;
  final void Function(String, String, Object)? _onConsumerError;

  /// Called around each drain (e.g. to batch UI reactions). Never throws
  /// into the dispatcher.
  final void Function()? onDrainStart;
  final void Function()? onDrainEnd;

  Future<int>? _running;
  bool _rerunRequested = false;

  /// Processes all pending events. Concurrent calls coalesce into the
  /// running drain (single-flight) plus one follow-up pass, so events
  /// committed during a drain are not missed.
  Future<int> drain() {
    final running = _running;
    if (running != null) {
      _rerunRequested = true;
      return running;
    }
    _safe(onDrainStart);
    final future = _drainLoop().whenComplete(() {
      _running = null;
      _safe(onDrainEnd);
    });
    _running = future;
    return future;
  }

  Future<int> _drainLoop() async {
    var processed = 0;
    // Each event is attempted at most once per drain; failures are
    // retried on a later drain, not in a tight loop.
    final attempted = <String>{};
    do {
      _rerunRequested = false;
      while (true) {
        final batch = await _store.pending(
          limit: batchSize,
          maxAttempts: maxAttempts,
          excludeIds: attempted,
        );
        if (batch.isEmpty) break;
        for (final event in batch) {
          attempted.add(event.id);
          if (await _deliver(event)) {
            await _store.markProcessed(event.id, _clock());
            processed++;
          } else {
            // attempts increments, so a poison event eventually leaves `pending`.
            await _store.recordFailure(event.id, 'consumer_failed');
          }
        }
      }
    } while (_rerunRequested);
    return processed;
  }

  static void _safe(void Function()? f) {
    try {
      f?.call();
    } catch (_) {}
  }

  Future<bool> _deliver(DomainEvent event) async {
    var allOk = true;
    for (final consumer in _consumers) {
      if (!consumer.accepts(event.type)) continue;
      try {
        await consumer.handle(event);
      } catch (e) {
        allOk = false;
        // Only IDs/types are reported; never the payload.
        _onConsumerError?.call(consumer.consumerId, event.type, e);
      }
    }
    return allOk;
  }
}
