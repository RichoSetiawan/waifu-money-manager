import 'package:material_ui/material_ui.dart';

abstract final class AegisTheme {
  static const _seed = Color(0xFF4F46E5); // indigo "aegis" shield

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final scheme = ColorScheme.fromSeed(seedColor: _seed, brightness: b);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      cardTheme: const CardThemeData(margin: EdgeInsets.zero),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    );
  }

  /// Semantic colours for money direction; independent of the seed.
  static Color income(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? const Color(0xFF6EE7B7) : const Color(0xFF047857);
  static Color expense(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
  static Color transfer(BuildContext c) => Theme.of(c).colorScheme.tertiary;
}
