import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';

abstract final class AppTheme {
  static const _navy = Color(0xFF102A43);
  static const _blue = Color(0xFF1769AA);
  static const _turquoise = Color(0xFF13B8A6);
  static const _background = Color(0xFFF5F8FC);
  static const _text = Color(0xFF172B4D);

  static final light = ThemeData(
    useMaterial3: true,
    // Une seule police dans toute l'application.
    fontFamily: VigieFonts.app,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _blue,
      primary: _blue,
      secondary: _turquoise,
      surface: Colors.white,
      error: const Color(0xFFDC4545),
    ),
    scaffoldBackgroundColor: _background,
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        color: _navy,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
      titleLarge: TextStyle(
        color: _text,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: TextStyle(color: _text, fontSize: 16, height: 1.5),
      bodyMedium: TextStyle(color: _text, fontSize: 14, height: 1.45),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: _background,
      foregroundColor: _navy,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 1,
      shadowColor: _navy.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: EdgeInsets.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: _blue,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: _navy,
        side: const BorderSide(color: Color(0xFFD8E1EC)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
