import 'dart:convert';

import '../events/domain_event.dart';
import 'app_database.dart';

/// Appends an event to the transactional outbox. Call inside the same
/// database transaction as the state change it describes (TDD §6.3).
extension OutboxWriter on AppDatabase {
  Future<void> appendEvent(DomainEvent event) => into(domainEvents).insert(
        DomainEventsCompanion.insert(
          id: event.id,
          eventType: event.type,
          payloadJson: jsonEncode(event.payload),
          createdAt: event.createdAtUtc.millisecondsSinceEpoch,
        ),
      );
}
