import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tema "biblioteca editorial": papel crema, verde profundo y ámbar, con
/// Fraunces para los títulos e Inter para el texto.
class AppTheme {
  static const green = Color(0xFF1F4D3F);
  static const amber = Color(0xFFF2C46D);

  /// Fondo oscuro cálido; también cierra el degradado de la ficha del libro.
  static const ink = Color(0xFF15130F);

  ThemeData getTheme() => _build(
    ColorScheme.fromSeed(seedColor: green).copyWith(
      primary: green,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFD3E6DD),
      onPrimaryContainer: const Color(0xFF0B2B21),
      secondary: const Color(0xFF8A5A12),
      onSecondary: Colors.white,
      secondaryContainer: amber,
      onSecondaryContainer: const Color(0xFF3D2A05),
      surface: const Color(0xFFFAF5EC),
      onSurface: const Color(0xFF22201C),
      onSurfaceVariant: const Color(0xFF6E675C),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF4EDE0),
      surfaceContainer: const Color(0xFFF1E9DA),
      surfaceContainerHigh: const Color(0xFFEDE4D3),
      surfaceContainerHighest: const Color(0xFFE8DDCA),
      outline: const Color(0xFF8A8275),
      outlineVariant: const Color(0xFFE0D5C0),
    ),
  );

  ThemeData getDarkTheme() => _build(
    ColorScheme.fromSeed(
      seedColor: green,
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF8FCBB5),
      onPrimary: const Color(0xFF06231A),
      primaryContainer: green,
      onPrimaryContainer: const Color(0xFFD3E6DD),
      secondary: amber,
      onSecondary: const Color(0xFF3D2A05),
      secondaryContainer: const Color(0xFF5A420F),
      onSecondaryContainer: const Color(0xFFFFE3AD),
      surface: ink,
      onSurface: const Color(0xFFEFE8DA),
      onSurfaceVariant: const Color(0xFFB5AC9C),
      surfaceContainerLowest: const Color(0xFF0F0E0B),
      surfaceContainerLow: const Color(0xFF1D1A15),
      surfaceContainer: const Color(0xFF221F19),
      surfaceContainerHigh: const Color(0xFF2B2720),
      surfaceContainerHighest: const Color(0xFF353027),
      outline: const Color(0xFF8F8777),
      outlineVariant: const Color(0xFF3B362C),
    ),
  );

  ThemeData _build(ColorScheme colors) {
    final base = ThemeData(useMaterial3: true, colorScheme: colors);
    final textTheme = _textTheme(base.textTheme);

    return base.copyWith(
      textTheme: textTheme,
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: colors.onSurface),
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceContainerLow,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: colors.surfaceContainerLow,
        selectedItemColor: colors.primary,
        unselectedItemColor: colors.onSurfaceVariant,
        selectedLabelStyle: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: textTheme.labelMedium,
      ),
      dividerTheme: DividerThemeData(color: colors.outlineVariant),
    );
  }

  TextTheme _textTheme(TextTheme base) {
    final body = GoogleFonts.interTextTheme(base);

    TextStyle? title(TextStyle? style) =>
        GoogleFonts.fraunces(textStyle: style, fontWeight: FontWeight.w600);

    return body.copyWith(
      displayLarge: title(base.displayLarge),
      displayMedium: title(base.displayMedium),
      displaySmall: title(base.displaySmall),
      headlineLarge: title(base.headlineLarge),
      headlineMedium: title(base.headlineMedium),
      headlineSmall: title(base.headlineSmall),
      titleLarge: title(base.titleLarge),
      titleMedium: title(base.titleMedium),
    );
  }
}
