import 'package:drift/drift.dart';

import '../../features/accounts/domain/account.dart';
import '../../features/categories/domain/category.dart';
import '../../features/ledger/domain/ledger_transaction.dart';
import 'app_database.dart';

DateTime fromMs(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
int toMs(DateTime t) => t.toUtc().millisecondsSinceEpoch;

extension AccountRowMapper on AccountRow {
  Account toDomain() => Account(
        id: id,
        name: name,
        type: type,
        currencyCode: currencyCode,
        openingBalanceMinor: openingBalanceMinor,
        isArchived: isArchived,
        sortOrder: sortOrder,
        createdAtUtc: fromMs(createdAt),
      );
}

extension AccountDomainMapper on Account {
  AccountsCompanion toCompanion() => AccountsCompanion(
        id: Value(id),
        name: Value(name),
        type: Value(type),
        currencyCode: Value(currencyCode),
        openingBalanceMinor: Value(openingBalanceMinor),
        isArchived: Value(isArchived),
        sortOrder: Value(sortOrder),
        createdAt: Value(toMs(createdAtUtc)),
      );
}

extension CategoryRowMapper on CategoryRow {
  Category toDomain() => Category(
        id: id,
        name: name,
        kind: kind,
        parentId: parentId,
        iconKey: iconKey,
        colorKey: colorKey,
        isSystem: isSystem,
        isArchived: isArchived,
        sortOrder: sortOrder,
      );
}

extension CategoryDomainMapper on Category {
  CategoriesCompanion toCompanion() => CategoriesCompanion(
        id: Value(id),
        name: Value(name),
        parentId: Value(parentId),
        kind: Value(kind),
        iconKey: Value(iconKey),
        colorKey: Value(colorKey),
        isSystem: Value(isSystem),
        isArchived: Value(isArchived),
        sortOrder: Value(sortOrder),
      );
}

LedgerEntry entryFromRows(
  TransactionRow t, {
  List<TransactionSplitRow> splits = const [],
  List<String> tags = const [],
}) =>
    LedgerEntry(
      id: t.id,
      type: t.type,
      status: t.status,
      amountMinor: t.amountMinor,
      currencyCode: t.currencyCode,
      accountId: t.accountId,
      counterAccountId: t.counterAccountId,
      occurredAtUtc: fromMs(t.occurredAtUtc),
      timezoneId: t.timezoneId,
      merchant: t.merchant,
      note: t.note,
      createdAtUtc: fromMs(t.createdAt),
      voidedAtUtc: t.voidedAt == null ? null : fromMs(t.voidedAt!),
      splits: [
        for (final s in splits)
          LedgerSplit(id: s.id, categoryId: s.categoryId, amountMinor: s.amountMinor, note: s.note),
      ],
      tags: tags,
    );
