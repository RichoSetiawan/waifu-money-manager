import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/mappers.dart';
import '../../../core/database/outbox_writer.dart';
import '../../../core/events/domain_event.dart';
import '../../../core/events/outbox_dispatcher.dart';
import '../../accounts/domain/account.dart';
import '../../categories/domain/category.dart';
import '../domain/ledger_transaction.dart';
import '../application/ledger_store.dart';

class DriftLedgerStore implements LedgerStore, OutboxStore {
  DriftLedgerStore(this._db);

  final AppDatabase _db;

  @override
  Future<T> transaction<T>(Future<T> Function() action) => _db.transaction(action);

  // ---------------------------------------------------------------- accounts

  @override
  Future<Account?> findAccount(String id) async {
    final row = await (_db.select(_db.accounts)..where((a) => a.id.equals(id))).getSingleOrNull();
    return row?.toDomain();
  }

  @override
  Future<void> insertAccount(Account account) =>
      _db.into(_db.accounts).insert(account.toCompanion());

  @override
  Future<void> updateAccount(Account account) async {
    await (_db.update(_db.accounts)..where((a) => a.id.equals(account.id))).write(account.toCompanion());
  }

  @override
  Future<bool> accountHasTransactions(String accountId) async {
    final row = await _db.customSelect(
      'SELECT EXISTS(SELECT 1 FROM transactions '
      'WHERE account_id = ?1 OR counter_account_id = ?1) AS has_tx',
      variables: [Variable.withString(accountId)],
      readsFrom: {_db.transactions},
    ).getSingle();
    return row.read<bool>('has_tx');
  }

  // -------------------------------------------------------------- categories

  @override
  Future<Map<String, Category>> findCategories(Set<String> ids) async {
    if (ids.isEmpty) return const {};
    final rows = await (_db.select(_db.categories)..where((c) => c.id.isIn(ids))).get();
    return {for (final r in rows) r.id: r.toDomain()};
  }

  @override
  Future<Category?> findCategory(String id) async {
    final row = await (_db.select(_db.categories)..where((c) => c.id.equals(id))).getSingleOrNull();
    return row?.toDomain();
  }

  @override
  Future<void> insertCategory(Category category) =>
      _db.into(_db.categories).insert(category.toCompanion());

  @override
  Future<void> updateCategory(Category category) async {
    await (_db.update(_db.categories)..where((c) => c.id.equals(category.id)))
        .write(category.toCompanion());
  }

  // ------------------------------------------------------------ transactions

  @override
  Future<LedgerEntry?> findTransaction(String id) async {
    final t = await (_db.select(_db.transactions)..where((x) => x.id.equals(id))).getSingleOrNull();
    if (t == null) return null;
    final splits =
        await (_db.select(_db.transactionSplits)..where((s) => s.transactionId.equals(id))).get();
    final tags = await (_db.select(_db.transactionTags)..where((s) => s.transactionId.equals(id))).get();
    return entryFromRows(t, splits: splits, tags: [for (final r in tags) r.tag]);
  }

  @override
  Future<void> insertTransaction(LedgerEntry e) async {
    await _db.into(_db.transactions).insert(TransactionsCompanion.insert(
          id: e.id,
          type: e.type,
          status: e.status,
          amountMinor: e.amountMinor,
          currencyCode: e.currencyCode,
          accountId: e.accountId,
          counterAccountId: Value(e.counterAccountId),
          occurredAtUtc: toMs(e.occurredAtUtc),
          timezoneId: e.timezoneId,
          merchant: Value(e.merchant),
          note: Value(e.note),
          createdAt: toMs(e.createdAtUtc),
        ));
    if (e.splits.isNotEmpty || e.tags.isNotEmpty) {
      await _db.batch((b) {
        for (final s in e.splits) {
          b.insert(
            _db.transactionSplits,
            TransactionSplitsCompanion.insert(
              id: s.id,
              transactionId: e.id,
              categoryId: s.categoryId,
              amountMinor: s.amountMinor,
              note: Value(s.note),
            ),
          );
        }
        for (final tag in e.tags) {
          b.insert(_db.transactionTags, TransactionTagsCompanion.insert(transactionId: e.id, tag: tag));
        }
      });
    }
  }

  @override
  Future<void> markVoided(String id, DateTime atUtc) async {
    await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(TransactionsCompanion(
      status: const Value(TransactionStatus.voided),
      voidedAt: Value(toMs(atUtc)),
    ));
  }

  // ------------------------------------------------------------------ outbox

  @override
  Future<void> appendEvent(DomainEvent event) => _db.appendEvent(event);

  @override
  Future<List<DomainEvent>> pending({
    required int limit,
    required int maxAttempts,
    Set<String> excludeIds = const {},
  }) async {
    final q = _db.select(_db.domainEvents)
      ..where((e) {
        var cond = e.processedAt.isNull() & e.attempts.isSmallerThanValue(maxAttempts);
        if (excludeIds.isNotEmpty) cond = cond & e.id.isNotIn(excludeIds);
        return cond;
      })
      ..orderBy([(e) => OrderingTerm.asc(e.createdAt), (e) => OrderingTerm.asc(e.id)])
      ..limit(limit);
    final rows = await q.get();
    return [
      for (final r in rows)
        DomainEvent(
          id: r.id,
          type: r.eventType,
          payload: (jsonDecode(r.payloadJson) as Map).cast<String, Object?>(),
          createdAtUtc: fromMs(r.createdAt),
          attempts: r.attempts,
        ),
    ];
  }

  @override
  Future<void> markProcessed(String eventId, DateTime atUtc) async {
    await (_db.update(_db.domainEvents)..where((e) => e.id.equals(eventId)))
        .write(DomainEventsCompanion(processedAt: Value(toMs(atUtc))));
  }

  @override
  Future<void> recordFailure(String eventId, String errorCode) async {
    await _db.customUpdate(
      'UPDATE domain_events SET attempts = attempts + 1, last_error = ?1 WHERE id = ?2',
      variables: [Variable.withString(errorCode), Variable.withString(eventId)],
      updates: {_db.domainEvents},
    );
  }
}
