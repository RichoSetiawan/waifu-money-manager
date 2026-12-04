enum TransactionType { income, expense, transfer }

enum TransactionStatus { draft, posted, voided }

extension TransactionTypeLabel on TransactionType {
  String get label => switch (this) {
        TransactionType.income => 'Pemasukan',
        TransactionType.expense => 'Pengeluaran',
        TransactionType.transfer => 'Transfer',
      };
}

class SplitLine {
  const SplitLine({required this.categoryId, required this.amountMinor, this.note});
  final String categoryId;
  final int amountMinor;
  final String? note;
}

/// Command input for creating a posted income/expense/transfer.
class TransactionDraft {
  const TransactionDraft({
    required this.type,
    required this.amountMinor,
    required this.currencyCode,
    required this.accountId,
    this.counterAccountId,
    required this.occurredAtUtc,
    required this.timezoneId,
    this.merchant,
    this.note,
    this.splits = const [],
    this.tags = const [],
  });

  final TransactionType type;
  final int amountMinor;
  final String currencyCode;
  final String accountId;
  final String? counterAccountId;
  final DateTime occurredAtUtc;
  final String timezoneId;
  final String? merchant;
  final String? note;
  final List<SplitLine> splits;
  final List<String> tags;

  /// Convenience for the common single-category case.
  factory TransactionDraft.simple({
    required TransactionType type,
    required int amountMinor,
    required String currencyCode,
    required String accountId,
    required String categoryId,
    required DateTime occurredAtUtc,
    required String timezoneId,
    String? merchant,
    String? note,
    List<String> tags = const [],
  }) =>
      TransactionDraft(
        type: type,
        amountMinor: amountMinor,
        currencyCode: currencyCode,
        accountId: accountId,
        occurredAtUtc: occurredAtUtc,
        timezoneId: timezoneId,
        merchant: merchant,
        note: note,
        splits: [SplitLine(categoryId: categoryId, amountMinor: amountMinor)],
        tags: tags,
      );
}

class LedgerSplit {
  const LedgerSplit({
    required this.id,
    required this.categoryId,
    required this.amountMinor,
    this.note,
  });
  final String id;
  final String categoryId;
  final int amountMinor;
  final String? note;
}

/// Read model of a stored transaction.
class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.type,
    required this.status,
    required this.amountMinor,
    required this.currencyCode,
    required this.accountId,
    this.counterAccountId,
    required this.occurredAtUtc,
    required this.timezoneId,
    this.merchant,
    this.note,
    required this.createdAtUtc,
    this.voidedAtUtc,
    this.splits = const [],
    this.tags = const [],
  });

  final String id;
  final TransactionType type;
  final TransactionStatus status;
  final int amountMinor;
  final String currencyCode;
  final String accountId;
  final String? counterAccountId;
  final DateTime occurredAtUtc;
  final String timezoneId;
  final String? merchant;
  final String? note;
  final DateTime createdAtUtc;
  final DateTime? voidedAtUtc;
  final List<LedgerSplit> splits;
  final List<String> tags;

  bool get isPosted => status == TransactionStatus.posted;
}

/// Tags are free text but normalised: trimmed, lower-case, `-` for spaces,
/// de-duplicated, max 32 chars. Suggested defaults come from the PRD.
abstract final class TagPolicy {
  static const suggested = ['needs', 'wants', 'impulsive', 'emergency'];

  static List<String> normalize(Iterable<String> raw) {
    final out = <String>[];
    for (final t in raw) {
      var n = t.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');
      if (n.startsWith('#')) n = n.substring(1);
      if (n.isEmpty) continue;
      if (n.length > 32) n = n.substring(0, 32);
      if (!out.contains(n)) out.add(n);
    }
    return out;
  }
}
