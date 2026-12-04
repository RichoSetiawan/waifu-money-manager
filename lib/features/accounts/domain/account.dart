enum AccountType { cash, bank, eWallet, savings, other }

extension AccountTypeLabel on AccountType {
  String get label => switch (this) {
        AccountType.cash => 'Tunai',
        AccountType.bank => 'Bank',
        AccountType.eWallet => 'E-Wallet',
        AccountType.savings => 'Tabungan',
        AccountType.other => 'Lainnya',
      };
}

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.currencyCode,
    required this.openingBalanceMinor,
    required this.isArchived,
    required this.sortOrder,
    required this.createdAtUtc,
  });

  final String id;
  final String name;
  final AccountType type;
  final String currencyCode;
  final int openingBalanceMinor;
  final bool isArchived;
  final int sortOrder;
  final DateTime createdAtUtc;

  bool get isActive => !isArchived;
}

/// Read model: account + balance derived from posted transactions.
class AccountBalance {
  const AccountBalance(this.account, this.balanceMinor);
  final Account account;
  final int balanceMinor;
}
