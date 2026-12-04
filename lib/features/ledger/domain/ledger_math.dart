import 'ledger_transaction.dart';

/// Reference (in-memory) implementation of balance and cash-flow math.
///
/// The repository computes the same numbers with SQL aggregates for speed;
/// integration tests assert both agree, so this file is the executable
/// specification of TDD §5.3 / §6.4.
abstract final class LedgerMath {
  /// balance = opening + income_in - expense_out - transfer_out + transfer_in
  /// over POSTED transactions only.
  static int balanceOf(String accountId, int openingBalanceMinor, Iterable<LedgerEntry> entries) {
    var balance = openingBalanceMinor;
    for (final e in entries) {
      if (e.status != TransactionStatus.posted) continue;
      balance += deltaFor(accountId, e);
    }
    return balance;
  }

  static int deltaFor(String accountId, LedgerEntry e) {
    switch (e.type) {
      case TransactionType.income:
        return e.accountId == accountId ? e.amountMinor : 0;
      case TransactionType.expense:
        return e.accountId == accountId ? -e.amountMinor : 0;
      case TransactionType.transfer:
        var d = 0;
        if (e.accountId == accountId) d -= e.amountMinor;
        if (e.counterAccountId == accountId) d += e.amountMinor;
        return d;
    }
  }

  static CashFlow cashFlow(Iterable<LedgerEntry> entries) {
    var income = 0;
    var expense = 0;
    for (final e in entries) {
      if (e.status != TransactionStatus.posted) continue;
      switch (e.type) {
        case TransactionType.income:
          income += e.amountMinor;
        case TransactionType.expense:
          expense += e.amountMinor;
        case TransactionType.transfer:
          break; // internal transfers are excluded from cash flow
      }
    }
    return CashFlow(incomeMinor: income, expenseMinor: expense);
  }
}

class CashFlow {
  const CashFlow({required this.incomeMinor, required this.expenseMinor});

  final int incomeMinor;
  final int expenseMinor;

  int get netMinor => incomeMinor - expenseMinor;

  /// v1 definition: (income - expense) / income. `null` when income is 0,
  /// because the ratio is undefined and must not be shown as 0% or -∞.
  double? get savingRate => incomeMinor <= 0 ? null : netMinor / incomeMinor;
}
