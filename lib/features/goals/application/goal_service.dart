import '../../../core/database/app_database.dart';
import '../../../core/database/outbox_writer.dart';
import '../../../core/errors/failures.dart';
import '../../../core/events/domain_event.dart';
import '../../../core/events/outbox_dispatcher.dart';
import '../../../core/ids.dart';
import '../../../core/money/currency.dart';
import '../data/goal_repository.dart';
import '../domain/goal.dart';

/// Goal commands (TDD §11.1). Contributions are virtual allocations: they
/// never create transactions and never change wallet balances.
class GoalService {
  GoalService(this._db, {IdGenerator? ids, Clock? clock, void Function()? onCommitted})
      : _repo = GoalRepository(_db),
        _ids = ids ?? uuidV4,
        _clock = clock ?? utcNow,
        _onCommitted = onCommitted;

  final AppDatabase _db;
  final GoalRepository _repo;
  final IdGenerator _ids;
  final Clock _clock;
  final void Function()? _onCommitted;

  GoalRepository get repository => _repo;

  List<ValidationIssue> _validate(String name, int targetMinor, String currency, AutoAllocationRule? rule) => [
        if (name.trim().isEmpty || name.trim().length > 60)
          const ValidationIssue('name_invalid', 'Nama target wajib diisi (maks. 60 karakter).', field: 'name'),
        if (targetMinor <= 0) const ValidationIssue('target_invalid', 'Nominal target harus lebih dari nol.', field: 'target'),
        if (Currencies.tryOf(currency) == null)
          const ValidationIssue('currency_unsupported', 'Mata uang belum didukung.', field: 'currency'),
        if (rule != null && (rule.percent < 1 || rule.percent > 100))
          const ValidationIssue('auto_percent', 'Persentase alokasi otomatis harus 1–100%.', field: 'auto'),
        if (rule?.capMinor != null && rule!.capMinor! <= 0)
          const ValidationIssue('auto_cap', 'Batas alokasi harus lebih dari nol.', field: 'auto'),
      ];

  Future<Goal> create({
    required String name,
    required int targetMinor,
    String currencyCode = 'IDR',
    DateTime? targetDateUtc,
    String iconKey = 'savings',
    int priority = 0,
    AutoAllocationRule? autoRule,
  }) async {
    final issues = _validate(name, targetMinor, currencyCode, autoRule);
    if (issues.isNotEmpty) throw ValidationFailure(issues);
    final goal = await _db.transaction(() async {
      final now = _clock();
      final g = Goal(
        id: _ids(),
        name: name.trim(),
        targetMinor: targetMinor,
        currencyCode: currencyCode.toUpperCase(),
        status: GoalStatus.active,
        iconKey: iconKey,
        priority: priority,
        createdAtUtc: now,
        targetDateUtc: targetDateUtc?.toUtc(),
        autoRule: autoRule,
      );
      await _repo.insert(g);
      await _db.appendEvent(
          DomainEvent(id: _ids(), type: EventTypes.goalCreated, payload: {'goalId': g.id}, createdAtUtc: now));
      return g;
    });
    _notify();
    return goal;
  }

  Future<void> update(
    String id, {
    required String name,
    required int targetMinor,
    DateTime? targetDateUtc,
    required String iconKey,
    required int priority,
    AutoAllocationRule? autoRule,
  }) async {
    await _db.transaction(() async {
      final g = await _repo.find(id);
      if (g == null) throw const NotFoundFailure('Target');
      final issues = _validate(name, targetMinor, g.currencyCode, autoRule);
      if (issues.isNotEmpty) throw ValidationFailure(issues);
      await _repo.replace(Goal(
        id: g.id,
        name: name.trim(),
        targetMinor: targetMinor,
        currencyCode: g.currencyCode,
        status: g.status,
        iconKey: iconKey,
        priority: priority,
        createdAtUtc: g.createdAtUtc,
        targetDateUtc: targetDateUtc?.toUtc(),
        completedAtUtc: g.completedAtUtc,
        autoRule: autoRule,
      ));
      // Lowering the target can complete the goal.
      await _checkCompletion(id, _clock());
    });
    _notify();
  }

  Future<void> setArchived(String id, bool archived) async {
    await _db.transaction(() async {
      final g = await _repo.find(id);
      if (g == null) throw const NotFoundFailure('Target');
      await _repo.replace(Goal(
        id: g.id,
        name: g.name,
        targetMinor: g.targetMinor,
        currencyCode: g.currencyCode,
        status: archived ? GoalStatus.archived : GoalStatus.active,
        iconKey: g.iconKey,
        priority: g.priority,
        createdAtUtc: g.createdAtUtc,
        targetDateUtc: g.targetDateUtc,
        completedAtUtc: g.completedAtUtc,
        autoRule: g.autoRule,
      ));
    });
  }

  /// Removes the goal and its virtual allocations. Ledger data and
  /// achievements already earned are not touched.
  Future<void> delete(String id) => _repo.delete(id);

  /// Manual allocation (positive) or release (negative).
  Future<void> contribute(String goalId, int amountMinor, {String? note}) async {
    if (amountMinor == 0) {
      throw ValidationFailure(const [ValidationIssue('amount_invalid', 'Nominal tidak boleh nol.', field: 'amount')]);
    }
    await _db.transaction(() async {
      final p = await _repo.progressOf(goalId);
      if (p == null) throw const NotFoundFailure('Target');
      if (!p.goal.isActive) throw const ConflictFailure('Target sudah diarsipkan.');
      if (amountMinor < 0 && -amountMinor > p.allocatedMinor) {
        throw const ConflictFailure('Nominal yang dilepas melebihi dana yang sudah dialokasikan.');
      }
      final now = _clock();
      final c = GoalContribution(
        id: _ids(),
        goalId: goalId,
        amountMinor: amountMinor,
        status: ContributionStatus.confirmed,
        createdAtUtc: now,
        note: _clean(note),
      );
      await _repo.insertContribution(c);
      await _contributionEvent(c, now);
      await _checkCompletion(goalId, now);
    });
    _notify();
  }

  Future<void> confirmProposal(String contributionId) async {
    await _db.transaction(() async {
      final c = await _repo.findContribution(contributionId);
      if (c == null || c.status != ContributionStatus.pending) {
        throw const ConflictFailure('Usulan alokasi sudah tidak berlaku.');
      }
      final now = _clock();
      await _repo.setContributionStatus(c.id, ContributionStatus.confirmed);
      await _contributionEvent(c, now);
      await _checkCompletion(c.goalId, now);
    });
    _notify();
  }

  Future<void> dismissProposal(String contributionId) async {
    final c = await _repo.findContribution(contributionId);
    if (c == null || c.status != ContributionStatus.pending) return;
    await _repo.setContributionStatus(c.id, ContributionStatus.dismissed);
  }

  /// Applies auto-allocation rules for a posted income. Idempotent: the
  /// unique (goal, source transaction) key prevents double allocation.
  Future<void> autoAllocate({
    required String transactionId,
    required int incomeMinor,
    required String accountId,
    required String currencyCode,
  }) async {
    await _db.transaction(() async {
      final plan = AutoAllocationPolicy.plan(
        incomeMinor: incomeMinor,
        incomeAccountId: accountId,
        currencyCode: currencyCode,
        goals: await _repo.activeProgress(),
      );
      final now = _clock();
      for (final a in plan) {
        final c = GoalContribution(
          id: _ids(),
          goalId: a.goalId,
          amountMinor: a.amountMinor,
          status: a.requireConfirmation ? ContributionStatus.pending : ContributionStatus.confirmed,
          createdAtUtc: now,
          sourceTransactionId: transactionId,
          note: 'Alokasi otomatis',
        );
        final inserted = await _repo.insertContribution(c);
        if (inserted && c.status == ContributionStatus.confirmed) {
          await _contributionEvent(c, now);
          await _checkCompletion(c.goalId, now);
        }
      }
    });
  }

  Future<void> reverseFromTransaction(String transactionId) =>
      _db.transaction(() => _repo.reverseFromSource(transactionId));

  Future<void> _contributionEvent(GoalContribution c, DateTime now) => _db.appendEvent(DomainEvent(
        id: _ids(),
        type: EventTypes.goalContributionAdded,
        payload: {'goalId': c.goalId, 'contributionId': c.id, 'positive': c.amountMinor > 0},
        createdAtUtc: now,
      ));

  /// Completion is a one-time milestone: `completed_at` is set once and a
  /// single `GoalCompleted` event is emitted.
  Future<void> _checkCompletion(String goalId, DateTime now) async {
    final p = await _repo.progressOf(goalId);
    if (p == null || p.goal.completedAtUtc != null || !p.reached) return;
    await _repo.markCompleted(goalId, now);
    await _db.appendEvent(
        DomainEvent(id: _ids(), type: EventTypes.goalCompleted, payload: {'goalId': goalId}, createdAtUtc: now));
  }

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  void _notify() {
    try {
      _onCommitted?.call();
    } catch (_) {}
  }
}

/// Outbox consumer for auto-allocation. Reads the committed income (the
/// goals module may see amounts; the character engine never does).
class GoalAutoAllocator implements EventConsumer {
  GoalAutoAllocator(this._db, this._service);
  final AppDatabase _db;
  final GoalService _service;

  @override
  String get consumerId => 'goal_auto_allocator';

  @override
  bool accepts(String eventType) =>
      eventType == EventTypes.incomePosted || eventType == EventTypes.transactionVoided;

  @override
  Future<void> handle(DomainEvent event) async {
    final txId = event.payload['transactionId'] as String?;
    if (txId == null) return;
    if (event.type == EventTypes.transactionVoided) {
      await _service.reverseFromTransaction(txId);
      return;
    }
    final tx = await (_db.select(_db.transactions)..where((t) => t.id.equals(txId))).getSingleOrNull();
    if (tx == null || tx.status.name != 'posted') return;
    await _service.autoAllocate(
      transactionId: tx.id,
      incomeMinor: tx.amountMinor,
      accountId: tx.accountId,
      currencyCode: tx.currencyCode,
    );
  }
}
