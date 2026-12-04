import 'dart:math';

import 'package:aegis_ledger/core/errors/failures.dart';
import 'package:aegis_ledger/core/events/domain_event.dart';
import 'package:aegis_ledger/core/events/outbox_dispatcher.dart';
import 'package:aegis_ledger/core/security/database_key_provider.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_transaction.dart';
import 'package:aegis_ledger/features/reports/application/csv_export.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryOutbox implements OutboxStore {
  final events = <String, DomainEvent>{};
  final processed = <String>{};
  final attempts = <String, int>{};

  void add(String id) =>
      events[id] = DomainEvent(id: id, type: EventTypes.expensePosted, payload: const {}, createdAtUtc: DateTime.utc(2026));

  @override
  Future<List<DomainEvent>> pending({required int limit, required int maxAttempts, Set<String> excludeIds = const {}}) async =>
      events.values
          .where((e) => !processed.contains(e.id) && (attempts[e.id] ?? 0) < maxAttempts && !excludeIds.contains(e.id))
          .take(limit)
          .toList();

  @override
  Future<void> markProcessed(String eventId, DateTime atUtc) async => processed.add(eventId);

  @override
  Future<void> recordFailure(String eventId, String errorCode) async =>
      attempts[eventId] = (attempts[eventId] ?? 0) + 1;
}

class _Consumer implements EventConsumer {
  _Consumer({this.failOn = const {}});
  final Set<String> failOn;
  final handled = <String>[];

  @override
  String get consumerId => 'test';

  @override
  bool accepts(String eventType) => true;

  @override
  Future<void> handle(DomainEvent event) async {
    if (failOn.contains(event.id)) throw StateError('boom');
    handled.add(event.id);
  }
}

class _MemorySecrets implements SecretStore {
  final map = <String, String>{};
  bool dropWrites = false;

  @override
  Future<String?> read(String key) async => map[key];

  @override
  Future<void> write(String key, String value) async {
    if (!dropWrites) map[key] = value;
  }
}

void main() {
  group('OutboxDispatcher', () {
    test('delivers and marks all events processed', () async {
      final store = _MemoryOutbox()..add('a')..add('b')..add('c');
      final c = _Consumer();
      final n = await OutboxDispatcher(store: store, consumers: [c], batchSize: 2).drain();
      expect(n, 3);
      expect(c.handled, ['a', 'b', 'c']);
      expect(store.processed, {'a', 'b', 'c'});
    });

    test('a failing consumer leaves the event pending without retry loops', () async {
      final store = _MemoryOutbox()..add('ok')..add('bad');
      final c = _Consumer(failOn: {'bad'});
      final errors = <String>[];
      final d = OutboxDispatcher(store: store, consumers: [c], onConsumerError: (id, type, e) => errors.add(type));
      await d.drain();
      expect(store.processed, {'ok'});
      expect(store.attempts['bad'], 1, reason: 'attempted once per drain, not hammered');
      expect(errors, [EventTypes.expensePosted]);

      await d.drain(); // e.g. next app start
      expect(store.attempts['bad'], 2);
    });

    test('poison events stop after maxAttempts', () async {
      final store = _MemoryOutbox()..add('bad');
      final d = OutboxDispatcher(store: store, consumers: [_Consumer(failOn: {'bad'})], maxAttempts: 2);
      for (var i = 0; i < 5; i++) {
        await d.drain();
      }
      expect(store.attempts['bad'], 2);
    });

    test('concurrent drains coalesce and pick up events added meanwhile', () async {
      final store = _MemoryOutbox()..add('a');
      final c = _Consumer();
      final d = OutboxDispatcher(store: store, consumers: [c]);
      final f1 = d.drain();
      store.add('b');
      final f2 = d.drain();
      await Future.wait([f1, f2]);
      expect(c.handled.toSet(), {'a', 'b'});
      expect(c.handled.length, 2, reason: 'no double delivery');
    });
  });

  group('DatabaseKeyProvider', () {
    test('creates and persists a 256-bit hex key for a new install', () async {
      final s = _MemorySecrets();
      final key = await DatabaseKeyProvider(s, random: Random(1)).obtainKey(databaseExists: false);
      expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(s.map[DatabaseKeyProvider.storageKey], key);
      expect(await DatabaseKeyProvider(s).obtainKey(databaseExists: true), key);
    });

    test('fails closed when the DB exists but the key is gone', () async {
      expect(() => DatabaseKeyProvider(_MemorySecrets()).obtainKey(databaseExists: true),
          throwsA(isA<DatabaseKeyUnavailableFailure>()));
    });

    test('fails when the keystore silently drops the write', () async {
      final s = _MemorySecrets()..dropWrites = true;
      expect(() => DatabaseKeyProvider(s).obtainKey(databaseExists: false),
          throwsA(isA<DatabaseKeyUnavailableFailure>()));
    });
  });

  group('CsvExport', () {
    LedgerEntry entry({String? merchant, String? note}) => LedgerEntry(
          id: 'tx1',
          type: TransactionType.expense,
          status: TransactionStatus.posted,
          amountMinor: 15000,
          currencyCode: 'IDR',
          accountId: 'acc',
          occurredAtUtc: DateTime.utc(2026, 11, 30, 17, 30), // 1 Dec 00:30 WIB
          timezoneId: 'Asia/Jakarta',
          merchant: merchant,
          note: note,
          createdAtUtc: DateTime.utc(2026),
          splits: const [LedgerSplit(id: 's', categoryId: 'food', amountMinor: 15000)],
          tags: const ['impulsive'],
        );

    test('exports local date, numeric amount and names', () {
      final csv = CsvExport.build([entry(merchant: 'Warung, Bu "Sri"')],
          accountNames: {'acc': 'Dompet'}, categoryNames: {'food': 'Makan'});
      final lines = csv.substring(1).split('\r\n');
      expect(lines.first, CsvExport.header.join(','));
      expect(lines[1], startsWith('2026-12-01,00:30,Asia/Jakarta,expense,posted,15000,IDR,Dompet,,Makan=15000,'));
      expect(lines[1], contains('"Warung, Bu ""Sri"""'));
    });

    test('neutralises spreadsheet formula injection', () {
      expect(CsvExport.escape('=HYPERLINK("x")'), '"\'=HYPERLINK(""x"")"');
      expect(CsvExport.escape('+62812'), "'+62812");
      expect(CsvExport.escape('-1+cmd'), "'-1+cmd");
      expect(CsvExport.escape('@SUM(A1)'), "'@SUM(A1)");
      expect(CsvExport.escape('15000'), '15000');
    });
  });
}
