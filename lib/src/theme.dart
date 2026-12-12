import 'package:material_ui/material_ui.dart';

/// يتحكم في الوضع اليدوي للثيم: تلقائي (حسب النظام)، فاتح، أو غامق.
final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(
  ThemeMode.system,
);

ThemeData buildAppTheme(Brightness brightness) {
  final ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF00695C),
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: scheme,
    visualDensity: VisualDensity.adaptivePlatformDensity,
  );
}

/// اسم الوضع الحالي بالعربية لعرضه في زر التبديل.
String themeModeLabel(ThemeMode mode) {
  switch (mode) {
    case ThemeMode.system:
      return 'تلقائي';
    case ThemeMode.light:
      return 'فاتح';
    case ThemeMode.dark:
      return 'غامق';
  }
}

IconData themeModeIcon(ThemeMode mode) {
  switch (mode) {
    case ThemeMode.system:
      return Icons.brightness_auto_outlined;
    case ThemeMode.light:
      return Icons.light_mode_outlined;
    case ThemeMode.dark:
      return Icons.dark_mode_outlined;
  }
}

ThemeMode nextThemeMode(ThemeMode mode) {
  switch (mode) {
    case ThemeMode.system:
      return ThemeMode.light;
    case ThemeMode.light:
      return ThemeMode.dark;
    case ThemeMode.dark:
      return ThemeMode.system;
  }
}
