import '../../../core/database/app_database.dart';
import '../../../core/database/outbox_writer.dart';
import '../../../core/errors/failures.dart';
import '../../../core/events/domain_event.dart';
import '../../../core/events/outbox_dispatcher.dart';
import '../../../core/ids.dart';
import '../../../core/money/currency.dart';
import '../../../core/time/time_zones.dart';
import '../../categories/domain/category.dart';
import '../data/budget_repository.dart';
import '../domain/budget.dart';

/// Budget commands (TDD §11.2).
class BudgetService {
  BudgetService(this._db, {IdGenerator? ids, Clock? clock, void Function()? onCommitted})
      : _repo = BudgetRepository(_db),
        _ids = ids ?? uuidV4,
        _clock = clock ?? utcNow,
        _onCommitted = onCommitted;

  final AppDatabase _db;
  final BudgetRepository _repo;
  final IdGenerator _ids;
  final Clock _clock;
  final void Function()? _onCommitted;

  Future<Budget> create({
    required String categoryId,
    required BudgetPeriodKind periodKind,
    required int limitMinor,
    String currencyCode = 'IDR',
    List<int> thresholds = BudgetPolicy.defaultThresholds,
  }) async {
    final normalized = BudgetPolicy.normalizeThresholds(thresholds);
    final issues = <ValidationIssue>[
      if (limitMinor <= 0) const ValidationIssue('limit_invalid', 'Batas anggaran harus lebih dari nol.', field: 'limit'),
      if (normalized == null)
        const ValidationIssue('thresholds_invalid', 'Ambang peringatan harus 1–200% (maks. 5).', field: 'thresholds'),
      if (Currencies.tryOf(currencyCode) == null)
        const ValidationIssue('currency_unsupported', 'Mata uang belum didukung.', field: 'currency'),
    ];
    if (issues.isNotEmpty) throw ValidationFailure(issues);

    final budget = await _db.transaction(() async {
      final cat = await (_db.select(_db.categories)..where((c) => c.id.equals(categoryId))).getSingleOrNull();
      if (cat == null) throw const NotFoundFailure('Kategori');
      if (cat.kind != CategoryKind.expense) {
        throw ValidationFailure(const [ValidationIssue('category_kind', 'Anggaran hanya untuk kategori pengeluaran.')]);
      }
      if (await _repo.existsFor(categoryId, periodKind, currencyCode.toUpperCase())) {
        throw const ConflictFailure('Anggaran untuk kategori dan periode ini sudah ada.');
      }
      final now = _clock();
      final b = Budget(
        id: _ids(),
        categoryId: categoryId,
        periodKind: periodKind,
        limitMinor: limitMinor,
        currencyCode: currencyCode.toUpperCase(),
        thresholds: normalized!,
        isArchived: false,
        createdAtUtc: now,
      );
      await _repo.insert(b);
      await _db.appendEvent(DomainEvent(
          id: _ids(), type: EventTypes.budgetCreated, payload: {'budgetId': b.id}, createdAtUtc: now));
      return b;
    });
    _notify();
    return budget;
  }

  Future<void> update(String id, {int? limitMinor, List<int>? thresholds}) async {
    if (limitMinor != null && limitMinor <= 0) {
      throw ValidationFailure(const [ValidationIssue('limit_invalid', 'Batas anggaran harus lebih dari nol.')]);
    }
    List<int>? normalized;
    if (thresholds != null) {
      normalized = BudgetPolicy.normalizeThresholds(thresholds);
      if (normalized == null) {
        throw ValidationFailure(const [ValidationIssue('thresholds_invalid', 'Ambang peringatan harus 1–200% (maks. 5).')]);
      }
    }
    if (await _repo.find(id) == null) throw const NotFoundFailure('Anggaran');
    await _repo.update(id, limitMinor: limitMinor, thresholds: normalized);
  }

  Future<void> setArchived(String id, bool archived) => _repo.update(id, isArchived: archived);

  /// Deleting a budget never touches transactions.
  Future<void> delete(String id) => _repo.delete(id);

  void _notify() {
    try {
      _onCommitted?.call();
    } catch (_) {}
  }
}

/// Outbox consumer: after an expense commits, checks the budgets it
/// touches and emits `BudgetThresholdCrossed` once per threshold per period
/// (TDD §11.2: "hanya saat melewati threshold"). Runs after commit, so a
/// bug here can never block recording an expense.
class BudgetMonitor implements EventConsumer {
  BudgetMonitor(this._db, {IdGenerator? ids, Clock? clock})
      : _repo = BudgetRepository(_db),
        _ids = ids ?? uuidV4,
        _clock = clock ?? utcNow;

  final AppDatabase _db;
  final BudgetRepository _repo;
  final IdGenerator _ids;
  final Clock _clock;

  @override
  String get consumerId => 'budget_monitor';

  @override
  bool accepts(String eventType) => eventType == EventTypes.expensePosted;

  @override
  Future<void> handle(DomainEvent event) async {
    final categoryIds = (event.payload['categoryIds'] as List?)?.cast<String>() ?? const <String>[];
    final occurredMs = event.payload['occurredAtUtcMs'] as int?;
    if (categoryIds.isEmpty || occurredMs == null) return;
    final tzRaw = event.payload['timezoneId'] as String?;
    final tz = (tzRaw != null && TimeZones.isSupported(tzRaw)) ? tzRaw : TimeZones.defaultZone;
    final occurred = DateTime.fromMillisecondsSinceEpoch(occurredMs, isUtc: true);
    final now = _clock();

    await _db.transaction(() async {
      for (final budget in await _repo.coveringCategories(categoryIds)) {
        final period = budget.periodKind.periodOf(occurred, tz);
        // Back-dated expenses in a closed period don't warn about the past.
        if (!period.contains(now)) continue;
        final spent = await _repo.spentIn(budget, period);
        final already = await _repo.alerted(budget.id, period.startMs);
        final crossed = BudgetPolicy.newlyCrossed(spent, budget.limitMinor, budget.thresholds, already);
        if (crossed.isEmpty) continue;
        for (final t in crossed) {
          await _repo.recordAlert(budget.id, period.startMs, t, now);
        }
        // One notification for the highest threshold crossed.
        await _db.appendEvent(DomainEvent(
          id: _ids(),
          type: EventTypes.budgetThresholdCrossed,
          payload: {
            'budgetId': budget.id,
            'categoryId': budget.categoryId,
            'threshold': crossed.last,
            'periodStartMs': period.startMs,
          },
          createdAtUtc: now,
        ));
      }
    });
  }
}
