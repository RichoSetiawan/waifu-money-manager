import '../../../core/errors/failures.dart';
import '../../../core/time/time_zones.dart';
import '../../accounts/domain/account.dart';
import '../../categories/domain/category.dart';
import 'ledger_transaction.dart';

/// Pure implementation of the transaction rules in TDD §5.3.
abstract final class TransactionValidator {
  static const maxTextLength = 200;

  static List<ValidationIssue> validate(
    TransactionDraft d, {
    required Account? account,
    required Account? counterAccount,
    required Map<String, Category> categories,
  }) {
    final issues = <ValidationIssue>[];

    if (d.amountMinor <= 0) {
      issues.add(const ValidationIssue('amount_not_positive', 'Nominal harus lebih dari nol.', field: 'amount'));
    }

    if (account == null) {
      issues.add(const ValidationIssue('account_missing', 'Akun tidak ditemukan.', field: 'account'));
    } else {
      if (account.isArchived) {
        issues.add(const ValidationIssue('account_archived', 'Akun sudah diarsipkan.', field: 'account'));
      }
      if (account.currencyCode != d.currencyCode) {
        issues.add(const ValidationIssue(
            'currency_mismatch', 'Mata uang transaksi berbeda dengan mata uang akun.', field: 'currency'));
      }
    }

    if (!TimeZones.isSupported(d.timezoneId)) {
      issues.add(const ValidationIssue('timezone_invalid', 'Zona waktu tidak dikenali.', field: 'timezone'));
    }

    if ((d.merchant?.length ?? 0) > maxTextLength) {
      issues.add(const ValidationIssue('merchant_too_long', 'Nama merchant terlalu panjang.', field: 'merchant'));
    }
    if ((d.note?.length ?? 0) > 1000) {
      issues.add(const ValidationIssue('note_too_long', 'Catatan terlalu panjang.', field: 'note'));
    }

    switch (d.type) {
      case TransactionType.transfer:
        _validateTransfer(d, account, counterAccount, issues);
      case TransactionType.income:
      case TransactionType.expense:
        _validateIncomeExpense(d, categories, issues);
    }
    return issues;
  }

  static void _validateTransfer(
    TransactionDraft d,
    Account? account,
    Account? counter,
    List<ValidationIssue> issues,
  ) {
    if (d.splits.isNotEmpty) {
      issues.add(const ValidationIssue(
          'transfer_has_splits', 'Transfer internal tidak memakai kategori.', field: 'splits'));
    }
    if (d.counterAccountId == null) {
      issues.add(const ValidationIssue(
          'transfer_target_missing', 'Pilih akun tujuan transfer.', field: 'counterAccount'));
      return;
    }
    if (d.counterAccountId == d.accountId) {
      issues.add(const ValidationIssue(
          'transfer_same_account', 'Akun sumber dan tujuan harus berbeda.', field: 'counterAccount'));
    }
    if (counter == null) {
      issues.add(const ValidationIssue(
          'transfer_target_missing', 'Akun tujuan tidak ditemukan.', field: 'counterAccount'));
      return;
    }
    if (counter.isArchived) {
      issues.add(const ValidationIssue(
          'transfer_target_archived', 'Akun tujuan sudah diarsipkan.', field: 'counterAccount'));
    }
    if (account != null && counter.currencyCode != account.currencyCode) {
      issues.add(const ValidationIssue('transfer_currency_mismatch',
          'Transfer v1 hanya antar-akun dengan mata uang yang sama.', field: 'counterAccount'));
    }
  }

  static void _validateIncomeExpense(
    TransactionDraft d,
    Map<String, Category> categories,
    List<ValidationIssue> issues,
  ) {
    if (d.counterAccountId != null) {
      issues.add(const ValidationIssue(
          'counter_account_not_allowed', 'Pemasukan/pengeluaran tidak memiliki akun tujuan.',
          field: 'counterAccount'));
    }
    if (d.splits.isEmpty) {
      issues.add(const ValidationIssue('splits_missing', 'Pilih minimal satu kategori.', field: 'splits'));
      return;
    }
    final expectedKind = d.type == TransactionType.income ? CategoryKind.income : CategoryKind.expense;
    var total = 0;
    final seen = <String>{};
    for (final s in d.splits) {
      if (s.amountMinor <= 0) {
        issues.add(const ValidationIssue(
            'split_not_positive', 'Nominal setiap kategori harus lebih dari nol.', field: 'splits'));
      }
      total += s.amountMinor;
      if (!seen.add(s.categoryId)) {
        issues.add(const ValidationIssue(
            'split_duplicate_category', 'Kategori yang sama dipakai lebih dari sekali.', field: 'splits'));
      }
      final c = categories[s.categoryId];
      if (c == null) {
        issues.add(const ValidationIssue('category_missing', 'Kategori tidak ditemukan.', field: 'splits'));
      } else {
        if (c.isArchived) {
          issues.add(const ValidationIssue('category_archived', 'Kategori sudah diarsipkan.', field: 'splits'));
        }
        if (c.kind != expectedKind) {
          issues.add(const ValidationIssue(
              'category_kind_mismatch', 'Jenis kategori tidak sesuai tipe transaksi.', field: 'splits'));
        }
      }
    }
    if (total != d.amountMinor) {
      issues.add(const ValidationIssue(
          'split_total_mismatch', 'Total rincian kategori harus sama dengan nominal transaksi.',
          field: 'splits'));
    }
  }

  /// Throws [ValidationFailure] if [validate] returns issues.
  static void ensureValid(
    TransactionDraft d, {
    required Account? account,
    required Account? counterAccount,
    required Map<String, Category> categories,
  }) {
    final issues = validate(d, account: account, counterAccount: counterAccount, categories: categories);
    if (issues.isNotEmpty) throw ValidationFailure(issues);
  }
}
