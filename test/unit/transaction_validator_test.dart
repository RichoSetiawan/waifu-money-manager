import 'package:aegis_ledger/features/accounts/domain/account.dart';
import 'package:aegis_ledger/features/categories/domain/category.dart';
import 'package:aegis_ledger/features/ledger/domain/ledger_transaction.dart';
import 'package:aegis_ledger/features/ledger/domain/transaction_validator.dart';
import 'package:flutter_test/flutter_test.dart';

Account _acc(String id, {String currency = 'IDR', bool archived = false}) => Account(
      id: id,
      name: id,
      type: AccountType.cash,
      currencyCode: currency,
      openingBalanceMinor: 0,
      isArchived: archived,
      sortOrder: 0,
      createdAtUtc: DateTime.utc(2026),
    );

Category _cat(String id, CategoryKind kind, {bool archived = false}) => Category(
      id: id,
      name: id,
      kind: kind,
      iconKey: 'label',
      colorKey: 'grey',
      isSystem: false,
      isArchived: archived,
      sortOrder: 0,
    );

void main() {
  final wallet = _acc('wallet');
  final bank = _acc('bank');
  final usdAcc = _acc('usd', currency: 'USD');
  final cats = {
    'food': _cat('food', CategoryKind.expense),
    'transport': _cat('transport', CategoryKind.expense),
    'salary': _cat('salary', CategoryKind.income),
    'old': _cat('old', CategoryKind.expense, archived: true),
  };
  final at = DateTime.utc(2026, 11, 29, 3);

  List<String> codes(TransactionDraft d, {Account? account, Account? counter, Map<String, Category>? categories}) =>
      TransactionValidator.validate(d,
              account: account ?? wallet, counterAccount: counter, categories: categories ?? cats)
          .map((i) => i.code)
          .toList();

  TransactionDraft expense({int amount = 15000, List<SplitLine>? splits, String? counter, String tz = 'Asia/Jakarta'}) =>
      TransactionDraft(
        type: TransactionType.expense,
        amountMinor: amount,
        currencyCode: 'IDR',
        accountId: 'wallet',
        counterAccountId: counter,
        occurredAtUtc: at,
        timezoneId: tz,
        splits: splits ?? [SplitLine(categoryId: 'food', amountMinor: amount)],
      );

  TransactionDraft transfer({String? to = 'bank', List<SplitLine> splits = const []}) => TransactionDraft(
        type: TransactionType.transfer,
        amountMinor: 50000,
        currencyCode: 'IDR',
        accountId: 'wallet',
        counterAccountId: to,
        occurredAtUtc: at,
        timezoneId: 'Asia/Jakarta',
        splits: splits,
      );

  group('income / expense', () {
    test('valid expense passes', () => expect(codes(expense()), isEmpty));

    test('valid income passes', () {
      final d = TransactionDraft.simple(
        type: TransactionType.income,
        amountMinor: 5000000,
        currencyCode: 'IDR',
        accountId: 'wallet',
        categoryId: 'salary',
        occurredAtUtc: at,
        timezoneId: 'Asia/Jakarta',
      );
      expect(codes(d), isEmpty);
    });

    test('amount must be positive', () {
      expect(codes(expense(amount: 0)), contains('amount_not_positive'));
      expect(codes(expense(amount: -1)), contains('amount_not_positive'));
    });

    test('split total must equal header amount', () {
      final d = expense(amount: 20000, splits: const [
        SplitLine(categoryId: 'food', amountMinor: 15000),
        SplitLine(categoryId: 'transport', amountMinor: 4000),
      ]);
      expect(codes(d), contains('split_total_mismatch'));
    });

    test('multi-category split that balances passes', () {
      final d = expense(amount: 20000, splits: const [
        SplitLine(categoryId: 'food', amountMinor: 15000),
        SplitLine(categoryId: 'transport', amountMinor: 5000),
      ]);
      expect(codes(d), isEmpty);
    });

    test('requires at least one split', () => expect(codes(expense(splits: const [])), contains('splits_missing')));

    test('category kind must match type', () {
      final d = expense(splits: const [SplitLine(categoryId: 'salary', amountMinor: 15000)]);
      expect(codes(d), contains('category_kind_mismatch'));
    });

    test('archived / unknown / duplicate categories are rejected', () {
      expect(codes(expense(splits: const [SplitLine(categoryId: 'old', amountMinor: 15000)])),
          contains('category_archived'));
      expect(codes(expense(splits: const [SplitLine(categoryId: 'nope', amountMinor: 15000)])),
          contains('category_missing'));
      expect(
          codes(expense(amount: 2, splits: const [
            SplitLine(categoryId: 'food', amountMinor: 1),
            SplitLine(categoryId: 'food', amountMinor: 1),
          ])),
          contains('split_duplicate_category'));
    });

    test('must not have a counter account', () {
      expect(codes(expense(counter: 'bank')), contains('counter_account_not_allowed'));
    });

    test('account must exist, be active and match currency', () {
      expect(
          TransactionValidator.validate(expense(), account: null, counterAccount: null, categories: cats)
              .map((e) => e.code),
          contains('account_missing'));
      expect(codes(expense(), account: _acc('wallet', archived: true)), contains('account_archived'));
      expect(codes(expense(), account: usdAcc), contains('currency_mismatch'));
    });

    test('timezone must be supported', () {
      expect(codes(expense(tz: 'Mars/Olympus')), contains('timezone_invalid'));
    });
  });

  group('transfer', () {
    test('valid transfer passes', () => expect(codes(transfer(), counter: bank), isEmpty));

    test('needs a target', () => expect(codes(transfer(to: null)), contains('transfer_target_missing')));

    test('source and target must differ', () {
      expect(codes(transfer(to: 'wallet'), counter: wallet), contains('transfer_same_account'));
    });

    test('categories are not allowed on transfers', () {
      expect(codes(transfer(splits: const [SplitLine(categoryId: 'food', amountMinor: 50000)]), counter: bank),
          contains('transfer_has_splits'));
    });

    test('v1 forbids cross-currency transfers', () {
      expect(codes(transfer(to: 'usd'), counter: usdAcc), contains('transfer_currency_mismatch'));
    });

    test('archived target is rejected', () {
      expect(codes(transfer(), counter: _acc('bank', archived: true)), contains('transfer_target_archived'));
    });
  });

  group('TagPolicy.normalize', () {
    test('trims, lowercases, dedupes and strips #', () {
      expect(TagPolicy.normalize([' Impulsive ', '#wants', 'impulsive', '', 'Late Night']),
          ['impulsive', 'wants', 'late-night']);
    });
  });
}
