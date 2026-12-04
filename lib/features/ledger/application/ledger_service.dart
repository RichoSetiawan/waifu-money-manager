import '../../../core/errors/failures.dart';
import '../../../core/events/domain_event.dart';
import '../../../core/ids.dart';
import '../../../core/money/currency.dart';
import '../../accounts/domain/account.dart';
import '../../categories/domain/category.dart';
import '../domain/ledger_transaction.dart';
import '../domain/transaction_validator.dart';
import 'ledger_store.dart';

/// Application use cases for the core ledger (Milestone 1).
///
/// [onCommitted] is invoked after a successful commit — typically
/// `OutboxDispatcher.drain`. Its failure can never undo the commit.
class LedgerService {
  LedgerService({
    required LedgerStore store,
    IdGenerator? ids,
    Clock? clock,
    void Function()? onCommitted,
  })  : _store = store,
        _ids = ids ?? uuidV4,
        _clock = clock ?? utcNow,
        _onCommitted = onCommitted;

  final LedgerStore _store;
  final IdGenerator _ids;
  final Clock _clock;
  final void Function()? _onCommitted;

  // ---------------------------------------------------------------- accounts

  Future<Account> createAccount({
    required String name,
    required AccountType type,
    String currencyCode = 'IDR',
    int openingBalanceMinor = 0,
    int sortOrder = 0,
  }) async {
    final trimmed = name.trim();
    final issues = <ValidationIssue>[
      if (trimmed.isEmpty) const ValidationIssue('name_empty', 'Nama akun wajib diisi.', field: 'name'),
      if (trimmed.length > 80) const ValidationIssue('name_too_long', 'Nama akun terlalu panjang.', field: 'name'),
      if (Currencies.tryOf(currencyCode) == null)
        const ValidationIssue('currency_unsupported', 'Mata uang belum didukung.', field: 'currency'),
    ];
    if (issues.isNotEmpty) throw ValidationFailure(issues);

    final account = Account(
      id: _ids(),
      name: trimmed,
      type: type,
      currencyCode: currencyCode.toUpperCase(),
      openingBalanceMinor: openingBalanceMinor,
      isArchived: false,
      sortOrder: sortOrder,
      createdAtUtc: _clock(),
    );
    await _store.insertAccount(account);
    return account;
  }

  Future<void> renameAccount(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 80) {
      throw ValidationFailure(const [ValidationIssue('name_invalid', 'Nama akun tidak valid.', field: 'name')]);
    }
    await _store.transaction(() async {
      final a = await _store.findAccount(id);
      if (a == null) throw const NotFoundFailure('Akun');
      await _store.updateAccount(_copyAccount(a, name: trimmed));
    });
  }

  /// Archiving hides an account from pickers but keeps its history.
  Future<void> setAccountArchived(String id, bool archived) async {
    await _store.transaction(() async {
      final a = await _store.findAccount(id);
      if (a == null) throw const NotFoundFailure('Akun');
      await _store.updateAccount(_copyAccount(a, isArchived: archived));
    });
  }

  /// Opening balance may only change while the account has no transactions;
  /// afterwards history must be corrected with explicit transactions.
  Future<void> setOpeningBalance(String id, int openingBalanceMinor) async {
    await _store.transaction(() async {
      final a = await _store.findAccount(id);
      if (a == null) throw const NotFoundFailure('Akun');
      if (await _store.accountHasTransactions(id)) {
        throw const ConflictFailure(
            'Saldo awal tidak bisa diubah setelah ada transaksi. Gunakan transaksi penyesuaian.');
      }
      await _store.updateAccount(_copyAccount(a, openingBalanceMinor: openingBalanceMinor));
    });
  }

  Account _copyAccount(Account a, {String? name, bool? isArchived, int? openingBalanceMinor}) => Account(
        id: a.id,
        name: name ?? a.name,
        type: a.type,
        currencyCode: a.currencyCode,
        openingBalanceMinor: openingBalanceMinor ?? a.openingBalanceMinor,
        isArchived: isArchived ?? a.isArchived,
        sortOrder: a.sortOrder,
        createdAtUtc: a.createdAtUtc,
      );

  // -------------------------------------------------------------- categories

  Future<Category> createCategory({
    required String name,
    required CategoryKind kind,
    String? parentId,
    String iconKey = 'label',
    String colorKey = 'grey',
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 60) {
      throw ValidationFailure(const [ValidationIssue('name_invalid', 'Nama kategori tidak valid.', field: 'name')]);
    }
    return _store.transaction(() async {
      if (parentId != null) {
        final parent = await _store.findCategory(parentId);
        if (parent == null) throw const NotFoundFailure('Kategori induk');
        if (parent.kind != kind) {
          throw ValidationFailure(const [
            ValidationIssue('parent_kind_mismatch', 'Jenis subkategori harus sama dengan induknya.')
          ]);
        }
        if (parent.parentId != null) {
          throw ValidationFailure(const [
            ValidationIssue('nesting_too_deep', 'Subkategori hanya boleh satu tingkat.')
          ]);
        }
      }
      final c = Category(
        id: _ids(),
        name: trimmed,
        kind: kind,
        parentId: parentId,
        iconKey: iconKey,
        colorKey: colorKey,
        isSystem: false,
        isArchived: false,
        sortOrder: 1000,
      );
      await _store.insertCategory(c);
      return c;
    });
  }

  Future<void> setCategoryArchived(String id, bool archived) async {
    await _store.transaction(() async {
      final c = await _store.findCategory(id);
      if (c == null) throw const NotFoundFailure('Kategori');
      await _store.updateCategory(Category(
        id: c.id,
        name: c.name,
        kind: c.kind,
        parentId: c.parentId,
        iconKey: c.iconKey,
        colorKey: c.colorKey,
        isSystem: c.isSystem,
        isArchived: archived,
        sortOrder: c.sortOrder,
      ));
    });
  }

  // ------------------------------------------------------------ transactions

  /// Creates a POSTED income, expense or transfer.
  Future<LedgerEntry> post(TransactionDraft input) async {
    final draft = _normalize(input);
    final entry = await _store.transaction(() async {
      final account = await _store.findAccount(draft.accountId);
      final counter =
          draft.counterAccountId == null ? null : await _store.findAccount(draft.counterAccountId!);
      final categories = await _store.findCategories({for (final s in draft.splits) s.categoryId});

      TransactionValidator.ensureValid(draft,
          account: account, counterAccount: counter, categories: categories);

      final now = _clock();
      final id = _ids();
      final entry = LedgerEntry(
        id: id,
        type: draft.type,
        status: TransactionStatus.posted,
        amountMinor: draft.amountMinor,
        currencyCode: draft.currencyCode,
        accountId: draft.accountId,
        counterAccountId: draft.counterAccountId,
        occurredAtUtc: draft.occurredAtUtc.toUtc(),
        timezoneId: draft.timezoneId,
        merchant: draft.merchant,
        note: draft.note,
        createdAtUtc: now,
        splits: [
          for (final s in draft.splits)
            LedgerSplit(id: _ids(), categoryId: s.categoryId, amountMinor: s.amountMinor, note: s.note),
        ],
        tags: draft.tags,
      );
      await _store.insertTransaction(entry);
      await _store.appendEvent(DomainEvent(
        id: _ids(),
        type: switch (draft.type) {
          TransactionType.income => EventTypes.incomePosted,
          TransactionType.expense => EventTypes.expensePosted,
          TransactionType.transfer => EventTypes.transferPosted,
        },
        payload: _payloadFor(entry),
        createdAtUtc: now,
      ));
      return entry;
    });
    _notifyCommitted();
    return entry;
  }

  /// Posted transactions are never deleted; voiding keeps the row for audit
  /// and removes it from balances and reports (TDD §5.1 rule 6).
  Future<void> voidTransaction(String id) async {
    await _store.transaction(() async {
      final e = await _store.findTransaction(id);
      if (e == null) throw const NotFoundFailure('Transaksi');
      if (e.status != TransactionStatus.posted) {
        throw const ConflictFailure('Hanya transaksi yang sudah diposting yang bisa dibatalkan.');
      }
      final now = _clock();
      await _store.markVoided(id, now);
      await _store.appendEvent(DomainEvent(
        id: _ids(),
        type: EventTypes.transactionVoided,
        payload: {'transactionId': id, 'transactionType': e.type.name},
        createdAtUtc: now,
      ));
    });
    _notifyCommitted();
  }

  TransactionDraft _normalize(TransactionDraft d) {
    String? clean(String? s) {
      final t = s?.trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    return TransactionDraft(
      type: d.type,
      amountMinor: d.amountMinor,
      currencyCode: d.currencyCode.toUpperCase(),
      accountId: d.accountId,
      counterAccountId: d.counterAccountId,
      occurredAtUtc: d.occurredAtUtc.toUtc(),
      timezoneId: d.timezoneId,
      merchant: clean(d.merchant),
      note: clean(d.note),
      splits: d.splits,
      tags: TagPolicy.normalize(d.tags),
    );
  }

  Map<String, Object?> _payloadFor(LedgerEntry e) => {
        'transactionId': e.id,
        'transactionType': e.type.name,
        'accountId': e.accountId,
        if (e.counterAccountId != null) 'counterAccountId': e.counterAccountId,
        'occurredAtUtcMs': e.occurredAtUtc.millisecondsSinceEpoch,
        'timezoneId': e.timezoneId,
        'categoryIds': [for (final s in e.splits) s.categoryId],
        'tags': e.tags,
      };

  void _notifyCommitted() {
    try {
      _onCommitted?.call();
    } catch (_) {
      // Side effects must never surface as a failed financial command.
    }
  }
}
