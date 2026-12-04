import 'package:material_ui/material_ui.dart';

import '../domain/category.dart';

/// Maps persisted `icon_key` / `color_key` strings to UI values. Keys (not
/// code points) are stored so the database stays independent of Flutter.
abstract final class CategoryStyle {
  static const icons = <String, IconData>{
    'restaurant': Icons.restaurant,
    'shopping_cart': Icons.shopping_cart,
    'directions_bus': Icons.directions_bus,
    'receipt': Icons.receipt_long,
    'home': Icons.home,
    'medical': Icons.medical_services,
    'school': Icons.school,
    'sports_esports': Icons.sports_esports,
    'videogame': Icons.videogame_asset,
    'shopping_bag': Icons.shopping_bag,
    'gift': Icons.card_giftcard,
    'more': Icons.more_horiz,
    'work': Icons.work,
    'star': Icons.star,
    'laptop': Icons.laptop_mac,
    'label': Icons.label,
    'pets': Icons.pets,
    'coffee': Icons.local_cafe,
    'savings': Icons.savings,
    'phone': Icons.smartphone,
  };

  static const colors = <String, Color>{
    'orange': Color(0xFFF97316),
    'green': Color(0xFF16A34A),
    'blue': Color(0xFF2563EB),
    'indigo': Color(0xFF4F46E5),
    'brown': Color(0xFF92400E),
    'red': Color(0xFFDC2626),
    'teal': Color(0xFF0D9488),
    'purple': Color(0xFF9333EA),
    'pink': Color(0xFFDB2777),
    'amber': Color(0xFFD97706),
    'deepOrange': Color(0xFFEA580C),
    'grey': Color(0xFF64748B),
    'cyan': Color(0xFF0891B2),
  };

  static IconData icon(String key) => icons[key] ?? Icons.label;
  static Color color(String key) => colors[key] ?? const Color(0xFF64748B);
}

class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({super.key, required this.iconKey, required this.colorKey, this.size = 40});
  final String iconKey;
  final String colorKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = CategoryStyle.color(colorKey);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.withValues(alpha: 0.15), shape: BoxShape.circle),
      child: Icon(CategoryStyle.icon(iconKey), color: c, size: size * 0.55),
    );
  }
}

/// One category row for pickers: icon + name, aligned the same for every
/// category; a subcategory shows its parent as a small caption instead of
/// being indented.
class CategoryLabel extends StatelessWidget {
  const CategoryLabel({super.key, required this.category, this.parentName, this.avatarSize = 24});
  final Category category;
  final String? parentName;
  final double avatarSize;

  @override
  Widget build(BuildContext context) {
    final caption = Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.outline);
    return Row(children: [
      CategoryAvatar(iconKey: category.iconKey, colorKey: category.colorKey, size: avatarSize),
      const SizedBox(width: 8),
      Flexible(child: Text(category.name, overflow: TextOverflow.ellipsis, maxLines: 1)),
      if (category.parentId != null && parentName != null) ...[
        const SizedBox(width: 6),
        Flexible(child: Text('· $parentName', style: caption, overflow: TextOverflow.ellipsis, maxLines: 1)),
      ],
    ]);
  }
}
