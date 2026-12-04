enum CategoryKind { income, expense }

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.kind,
    this.parentId,
    required this.iconKey,
    required this.colorKey,
    required this.isSystem,
    required this.isArchived,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final CategoryKind kind;
  final String? parentId;
  final String iconKey;
  final String colorKey;
  final bool isSystem;
  final bool isArchived;
  final int sortOrder;

  bool get isActive => !isArchived;
}

/// Seed data inserted on first database creation. IDs are stable so that
/// backups from different installs map to the same system categories.
class CategorySeed {
  const CategorySeed(this.id, this.name, this.kind, this.iconKey, this.colorKey, {this.parentId});
  final String id;
  final String name;
  final CategoryKind kind;
  final String iconKey;
  final String colorKey;
  final String? parentId;
}

abstract final class DefaultCategories {
  static const all = <CategorySeed>[
    // Expense
    CategorySeed('sys.exp.food', 'Makan & Minum', CategoryKind.expense, 'restaurant', 'orange'),
    CategorySeed('sys.exp.groceries', 'Belanja Harian', CategoryKind.expense, 'shopping_cart', 'green'),
    CategorySeed('sys.exp.transport', 'Transportasi', CategoryKind.expense, 'directions_bus', 'blue'),
    CategorySeed('sys.exp.bills', 'Tagihan & Utilitas', CategoryKind.expense, 'receipt', 'indigo'),
    CategorySeed('sys.exp.housing', 'Tempat Tinggal', CategoryKind.expense, 'home', 'brown'),
    CategorySeed('sys.exp.health', 'Kesehatan', CategoryKind.expense, 'medical', 'red'),
    CategorySeed('sys.exp.education', 'Pendidikan', CategoryKind.expense, 'school', 'teal'),
    CategorySeed('sys.exp.entertainment', 'Hiburan', CategoryKind.expense, 'sports_esports', 'purple'),
    CategorySeed('sys.exp.games', 'Game & Top-up', CategoryKind.expense, 'videogame', 'pink',
        parentId: 'sys.exp.entertainment'),
    CategorySeed('sys.exp.shopping', 'Belanja', CategoryKind.expense, 'shopping_bag', 'amber'),
    CategorySeed('sys.exp.gifts', 'Hadiah & Donasi', CategoryKind.expense, 'gift', 'deepOrange'),
    CategorySeed('sys.exp.other', 'Lainnya', CategoryKind.expense, 'more', 'grey'),
    // Income
    CategorySeed('sys.inc.salary', 'Gaji', CategoryKind.income, 'work', 'green'),
    CategorySeed('sys.inc.bonus', 'Bonus', CategoryKind.income, 'star', 'amber'),
    CategorySeed('sys.inc.freelance', 'Freelance', CategoryKind.income, 'laptop', 'cyan'),
    CategorySeed('sys.inc.gift', 'Hadiah Diterima', CategoryKind.income, 'gift', 'pink'),
    CategorySeed('sys.inc.other', 'Pemasukan Lain', CategoryKind.income, 'more', 'grey'),
  ];
}
