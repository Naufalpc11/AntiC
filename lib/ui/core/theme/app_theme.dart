import 'package:flutter/material.dart';

/// Clean light-blue Material 3 theme inspired by Google Calendar.
class AppTheme {
  const AppTheme._();

  static const Color primaryBlue = Color(0xFF1A73E8);
  static const Color darkPrimaryBlue = Color(0xFF8AB4F8);
  static const Color softBlue = Color(0xFFE8F0FE);
  static const Color activeNavBlue = Color(0xFFD2E3FC);
  static const Color darkSoftBlue = Color(0xFF1E3250);
  static const Color streakAmber = Color(0xFFD97706);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = isDark
        ? const ColorScheme.dark(
            primary: darkPrimaryBlue,
            onPrimary: Color(0xFF0A2444),
            primaryContainer: darkSoftBlue,
            onPrimaryContainer: Color(0xFFD2E3FC),
            secondary: Color(0xFF8AB4F8),
            onSecondary: Color(0xFF0A2444),
            surface: Color(0xFF1B1F26),
            onSurface: Color(0xFFE8EAED),
            onSurfaceVariant: Color(0xFF9AA0A6),
            outline: Color(0xFF3C434F),
            outlineVariant: Color(0xFF2A303A),
            surfaceContainerHighest: Color(0xFF262C35),
            error: Color(0xFFF28B82),
            onError: Color(0xFF3B0907),
          )
        : const ColorScheme.light(
            primary: primaryBlue,
            onPrimary: Colors.white,
            primaryContainer: softBlue,
            onPrimaryContainer: Color(0xFF174EA6),
            secondary: primaryBlue,
            onSecondary: Colors.white,
            surface: Colors.white,
            onSurface: Color(0xFF1F2328),
            onSurfaceVariant: Color(0xFF5F6368),
            outline: Color(0xFFD2D8E0),
            outlineVariant: Color(0xFFE3E8EF),
            surfaceContainerHighest: Color(0xFFF1F4F8),
            error: Color(0xFFD93025),
            onError: Colors.white,
          );

    final scaffoldBg = isDark
        ? const Color(0xFF111317)
        : const Color(0xFFF6F8FC);
    final cardBg = isDark ? const Color(0xFF1B1F26) : Colors.white;
    final dividerColor = colorScheme.outlineVariant;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      dividerTheme: DividerThemeData(
        color: dividerColor,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: dividerColor),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF161A20) : Colors.white,
        elevation: 0,
        height: 68,
        surfaceTintColor: Colors.transparent,
        indicatorColor: isDark ? darkSoftBlue : activeNavBlue,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? (isDark ? const Color(0xFFD2E3FC) : const Color(0xFF174EA6))
                : colorScheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected
                ? (isDark ? const Color(0xFFD2E3FC) : const Color(0xFF174EA6))
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 2,
        backgroundColor: isDark
            ? const Color(0xFF2B313B)
            : const Color(0xFF20242A),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      ),
    );
  }
}
