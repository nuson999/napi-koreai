import 'package:material_ui/material_ui.dart';

abstract final class C {
  static const paper = Color(0xFFF8FAF8);
  static const card = Colors.white;
  static const ink = Color(0xFF1C2B2D);
  static const muted = Color(0xFF56656A);
  static const line = Color(0xFFDCE4E0);
  static const jade = Color(0xFF2B6B60);
  static const jadeSoft = Color(0xFFE2EFEA);
  static const brick = Color(0xFFA8402B);
  static const brickSoft = Color(0xFFF9E8E3);
}

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: C.jade).copyWith(
    primary: C.jade,
    onPrimary: Colors.white,
    surface: C.paper,
    onSurface: C.ink,
    onSurfaceVariant: C.muted,
    outlineVariant: C.line,
    error: C.brick,
    secondaryContainer: C.jadeSoft,
    onSecondaryContainer: C.jade,
  );
  final base = ThemeData(colorScheme: scheme, scaffoldBackgroundColor: C.paper);
  const buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
  );
  const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
  return base.copyWith(
    textTheme: base.textTheme
        .copyWith(
          headlineSmall: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
          titleLarge: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            height: 1.3,
          ),
          titleMedium: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
          bodyLarge: const TextStyle(fontSize: 16, height: 1.5),
          bodyMedium: const TextStyle(fontSize: 15, height: 1.45),
          bodySmall: const TextStyle(fontSize: 13, height: 1.4),
        )
        .apply(bodyColor: C.ink, displayColor: C.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: C.paper,
      foregroundColor: C.ink,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: C.ink,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: buttonShape,
        textStyle: buttonText,
        side: const BorderSide(color: C.line),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: C.card,
      indicatorColor: C.jadeSoft,
      elevation: 0,
    ),
    dividerTheme: const DividerThemeData(color: C.line, space: 1, thickness: 1),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
