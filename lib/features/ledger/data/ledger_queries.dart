import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/mappers.dart';
import '../../../core/time/report_period.dart';
import '../../accounts/domain/account.dart';
import '../../categories/domain/category.dart';
import '../domain/ledger_math.dart';
import '../domain/ledger_transaction.dart';

class TransactionFilter {
  const TransactionFilter({
    this.accountId,
    this.type,
    this.status,
    this.period,
    this.search,
    this.categoryId,
  });

  final String? accountId;
  final TransactionType? type;
  final TransactionStatus? status;
  final ReportPeriod? period;
  final String? search;
  final String? categoryId;

  TransactionFilter copyWith({
    String? Function()? accountId,
    TransactionType? Function()? type,
    ReportPeriod? Function()? period,
    String? Function()? search,
    String? Function()? categoryId,
  }) =>
      TransactionFilter(
        accountId: accountId != null ? accountId() : this.accountId,
        type: type != null ? type() : this.type,
        status: status,
        period: period != null ? period() : this.period,
        search: search != null ? search() : this.search,
        categoryId: categoryId != null ? categoryId() : this.categoryId,
      );
}

/// Keyset cursor: (occurred_at_utc, id) of the last row of a page.
class PageCursor {
  const PageCursor(this.occurredAtMs, this.id);
  final int occurredAtMs;
  final String id;
}

class TransactionPage {
  const TransactionPage(this.entries, this.next);
  final List<LedgerEntry> entries;
  final PageCursor? next;
}

class CategoryTotal {
  const CategoryTotal({required this.categoryId, required this.totalMinor, required this.count});
  final String categoryId;
  final int totalMinor;
  final int count;
}

/// Read-side queries for the UI. Every stream re-emits when the tables it
/// reads from change, so the UI never polls (TDD §13).
class LedgerQueries {
  LedgerQueries(this._db);

  final AppDatabase _db;

  static const pageSize = 50;

  // ------------------------------------------------------------- accounts

  static const _balanceSql = '''
SELECT a.*,
  a.opening_balance_minor + COALESCE((
    SELECT SUM(CASE
      WHEN t.type = 'income'   AND t.account_id = a.id THEN t.amount_minor
      WHEN t.type = 'expense'  AND t.account_id = a.id THEN -t.amount_minor
      WHEN t.type = 'transfer' AND t.account_id = a.id THEN -t.amount_minor
      WHEN t.type = 'transfer' AND t.counter_account_id = a.id THEN t.amount_minor
      ELSE 0 END)
    FROM transactions t
    WHERE t.status = 'posted' AND (t.account_id = a.id OR t.counter_account_id = a.id)
  ), 0) AS balance_minor
FROM accounts a
''';

  Stream<List<AccountBalance>> watchAccountBalances({bool includeArchived = false}) {
    final where = includeArchived ? '' : 'WHERE a.is_archived = 0 ';
    return _db
        .customSelect('$_balanceSql${where}ORDER BY a.is_archived, a.sort_order, a.name',
            readsFrom: {_db.accounts, _db.transactions})
        .watch()
        .map((rows) => [for (final r in rows) AccountBalance(_accountFrom(r), r.read<int>('balance_minor'))]);
  }

  Future<int> balanceOf(String accountId) async {
    final r = await _db.customSelect('${_balanceSql}WHERE a.id = ?1',
        variables: [Variable.withString(accountId)], readsFrom: {_db.accounts, _db.transactions}).getSingle();
    return r.read<int>('balance_minor');
  }

  Stream<List<Account>> watchAccounts({bool includeArchived = false}) {
    final q = _db.select(_db.accounts)
      ..orderBy([(a) => OrderingTerm.asc(a.sortOrder), (a) => OrderingTerm.asc(a.name)]);
    if (!includeArchived) q.where((a) => a.isArchived.equals(false));
    return q.watch().map((rows) => [for (final r in rows) r.toDomain()]);
  }

  Account _accountFrom(QueryRow r) => Account(
        id: r.read<String>('id'),
        name: r.read<String>('name'),
        type: AccountType.values.byName(r.read<String>('type')),
        currencyCode: r.read<String>('currency_code'),
        openingBalanceMinor: r.read<int>('opening_balance_minor'),
        isArchived: r.read<bool>('is_archived'),
        sortOrder: r.read<int>('sort_order'),
        createdAtUtc: fromMs(r.read<int>('created_at')),
      );

  // ----------------------------------------------------------- categories

  Stream<List<Category>> watchCategories({CategoryKind? kind, bool includeArchived = false}) {
    final q = _db.select(_db.categories)
      ..orderBy([(c) => OrderingTerm.asc(c.sortOrder), (c) => OrderingTerm.asc(c.name)]);
    q.where((c) {
      Expression<bool> cond = const Constant(true);
      if (kind != null) cond = cond & c.kind.equalsValue(kind);
      if (!includeArchived) cond = cond & c.isArchived.equals(false);
      return cond;
    });
    return q.watch().map((rows) => [for (final r in rows) r.toDomain()]);
  }

  // --------------------------------------------------------- transactions

  /// Emits whenever ledger tables change; the paged list uses it to reload.
  Stream<void> watchLedgerChanges() => _db
      .tableUpdates(TableUpdateQuery.onAllTables(
          [_db.transactions, _db.transactionSplits, _db.accounts, _db.categories]))
      .map((_) {});

  Future<TransactionPage> page(
    TransactionFilter filter, {
    PageCursor? after,
    int limit = pageSize,
  }) async {
    final where = <String>[];
    final vars = <Variable>[];

    if (filter.accountId != null) {
      where.add('(t.account_id = ? OR t.counter_account_id = ?)');
      vars
        ..add(Variable.withString(filter.accountId!))
        ..add(Variable.withString(filter.accountId!));
    }
    if (filter.type != null) {
      where.add('t.type = ?');
      vars.add(Variable.withString(filter.type!.name));
    }
    if (filter.status != null) {
      where.add('t.status = ?');
      vars.add(Variable.withString(filter.status!.name));
    }
    if (filter.period != null) {
      where.add('t.occurred_at_utc >= ? AND t.occurred_at_utc < ?');
      vars
        ..add(Variable.withInt(filter.period!.startMs))
        ..add(Variable.withInt(filter.period!.endMs));
    }
    if (filter.categoryId != null) {
      where.add('EXISTS (SELECT 1 FROM transaction_splits s '
          'LEFT JOIN categories c ON c.id = s.category_id '
          'WHERE s.transaction_id = t.id AND (s.category_id = ? OR c.parent_id = ?))');
      vars
        ..add(Variable.withString(filter.categoryId!))
        ..add(Variable.withString(filter.categoryId!));
    }
    final search = filter.search?.trim().toLowerCase();
    if (search != null && search.isNotEmpty) {
      where.add("(instr(lower(coalesce(t.merchant, '')), ?) > 0 "
          "OR instr(lower(coalesce(t.note, '')), ?) > 0)");
      vars
        ..add(Variable.withString(search))
        ..add(Variable.withString(search));
    }
    if (after != null) {
      where.add('(t.occurred_at_utc < ? OR (t.occurred_at_utc = ? AND t.id < ?))');
      vars
        ..add(Variable.withInt(after.occurredAtMs))
        ..add(Variable.withInt(after.occurredAtMs))
        ..add(Variable.withString(after.id));
    }

    final sql = StringBuffer('SELECT t.* FROM transactions t');
    if (where.isNotEmpty) sql.write(' WHERE ${where.join(' AND ')}');
    sql.write(' ORDER BY t.occurred_at_utc DESC, t.id DESC LIMIT ?');
    vars.add(Variable.withInt(limit + 1));

    final rows = await _db.customSelect(sql.toString(), variables: vars, readsFrom: {_db.transactions}).get();
    final hasMore = rows.length > limit;
    final pageRows = hasMore ? rows.sublist(0, limit) : rows;
    final txRows = [for (final r in pageRows) _txFrom(r)];
    final entries = await _hydrate(txRows);
    final next = hasMore ? PageCursor(txRows.last.occurredAtUtc, txRows.last.id) : null;
    return TransactionPage(entries, next);
  }

  /// All matching transactions, oldest first — used by CSV export. Reads in
  /// pages internally so huge histories don't spike memory during the query.
  Future<List<LedgerEntry>> all(TransactionFilter filter) async {
    final out = <LedgerEntry>[];
    PageCursor? cursor;
    do {
      final p = await page(filter, after: cursor, limit: 500);
      out.addAll(p.entries);
      cursor = p.next;
    } while (cursor != null);
    return out.reversed.toList();
  }

  Future<List<LedgerEntry>> _hydrate(List<TransactionRow> txRows) async {
    if (txRows.isEmpty) return const [];
    final ids = [for (final t in txRows) t.id];
    final splits = await (_db.select(_db.transactionSplits)..where((s) => s.transactionId.isIn(ids))).get();
    final tags = await (_db.select(_db.transactionTags)..where((s) => s.transactionId.isIn(ids))).get();
    final splitsBy = <String, List<TransactionSplitRow>>{};
    for (final s in splits) {
      (splitsBy[s.transactionId] ??= []).add(s);
    }
    final tagsBy = <String, List<String>>{};
    for (final t in tags) {
      (tagsBy[t.transactionId] ??= []).add(t.tag);
    }
    return [
      for (final t in txRows) entryFromRows(t, splits: splitsBy[t.id] ?? const [], tags: tagsBy[t.id] ?? const []),
    ];
  }

  TransactionRow _txFrom(QueryRow r) => TransactionRow(
        id: r.read<String>('id'),
        type: TransactionType.values.byName(r.read<String>('type')),
        status: TransactionStatus.values.byName(r.read<String>('status')),
        amountMinor: r.read<int>('amount_minor'),
        currencyCode: r.read<String>('currency_code'),
        accountId: r.read<String>('account_id'),
        counterAccountId: r.readNullable<String>('counter_account_id'),
        occurredAtUtc: r.read<int>('occurred_at_utc'),
        timezoneId: r.read<String>('timezone_id'),
        merchant: r.readNullable<String>('merchant'),
        note: r.readNullable<String>('note'),
        createdAt: r.read<int>('created_at'),
        voidedAt: r.readNullable<int>('voided_at'),
      );

  // -------------------------------------------------------------- reports

  /// Income/expense totals for a period. Transfers are excluded (TDD §6.4).
  Stream<CashFlow> watchCashFlow(ReportPeriod period, {String currencyCode = 'IDR'}) {
    return _db.customSelect(
      '''
SELECT
  COALESCE(SUM(CASE WHEN type = 'income'  THEN amount_minor END), 0) AS income,
  COALESCE(SUM(CASE WHEN type = 'expense' THEN amount_minor END), 0) AS expense
FROM transactions
WHERE status = 'posted' AND currency_code = ?1
  AND occurred_at_utc >= ?2 AND occurred_at_utc < ?3
''',
      variables: [
        Variable.withString(currencyCode),
        Variable.withInt(period.startMs),
        Variable.withInt(period.endMs),
      ],
      readsFrom: {_db.transactions},
    ).watchSingle().map((r) => CashFlow(incomeMinor: r.read<int>('income'), expenseMinor: r.read<int>('expense')));
  }

  /// Totals per category (leaf) for income or expense, largest first.
  Stream<List<CategoryTotal>> watchCategoryTotals(
    ReportPeriod period,
    TransactionType type, {
    String currencyCode = 'IDR',
  }) {
    assert(type != TransactionType.transfer);
    return _db.customSelect(
      '''
SELECT s.category_id AS category_id, SUM(s.amount_minor) AS total, COUNT(DISTINCT t.id) AS cnt
FROM transaction_splits s
JOIN transactions t ON t.id = s.transaction_id
WHERE t.status = 'posted' AND t.type = ?1 AND t.currency_code = ?2
  AND t.occurred_at_utc >= ?3 AND t.occurred_at_utc < ?4
GROUP BY s.category_id
ORDER BY total DESC
''',
      variables: [
        Variable.withString(type.name),
        Variable.withString(currencyCode),
        Variable.withInt(period.startMs),
        Variable.withInt(period.endMs),
      ],
      readsFrom: {_db.transactions, _db.transactionSplits},
    ).watch().map((rows) => [
          for (final r in rows)
            CategoryTotal(
              categoryId: r.read<String>('category_id'),
              totalMinor: r.read<int>('total'),
              count: r.read<int>('cnt'),
            ),
        ]);
  }
}
