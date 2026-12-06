import 'package:flutter/material.dart';

class CoursePalette {
  final Color bgLight;
  final Color fgLight;
  final Color accent;
  final Color bgDark;
  final Color fgDark;

  const CoursePalette({
    required this.bgLight,
    required this.fgLight,
    required this.accent,
    required this.bgDark,
    required this.fgDark,
  });

  static const List<CoursePalette> presets = [
    // Deep Ocean Indigo
    CoursePalette(
      bgLight: Color(0xFFEAF2FF),
      fgLight: Color(0xFF163D7A),
      accent: Color(0xFF2B6CB0),
      bgDark: Color(0xFF1B2B45),
      fgDark: Color(0xFFC5DCFF),
    ),
    // Emerald Pine
    CoursePalette(
      bgLight: Color(0xFFE7F7F0),
      fgLight: Color(0xFF134E3A),
      accent: Color(0xFF1F8A65),
      bgDark: Color(0xFF16352B),
      fgDark: Color(0xFFB5F0D7),
    ),
    // Warm Amber Ochre
    CoursePalette(
      bgLight: Color(0xFFFFF3E0),
      fgLight: Color(0xFF6B3C09),
      accent: Color(0xFFD97706),
      bgDark: Color(0xFF3A2812),
      fgDark: Color(0xFFFFDFB0),
    ),
    // Terracotta Coral
    CoursePalette(
      bgLight: Color(0xFFFDECEB),
      fgLight: Color(0xFF7A2220),
      accent: Color(0xFFD14343),
      bgDark: Color(0xFF3D1D1E),
      fgDark: Color(0xFFFFC8C6),
    ),
    // Teal Slate
    CoursePalette(
      bgLight: Color(0xFFE4F6F8),
      fgLight: Color(0xFF134A54),
      accent: Color(0xFF0E8799),
      bgDark: Color(0xFF153238),
      fgDark: Color(0xFFB3ECF3),
    ),
    // Soft Plum
    CoursePalette(
      bgLight: Color(0xFFF3ECFF),
      fgLight: Color(0xFF47217A),
      accent: Color(0xFF7C4DFF),
      bgDark: Color(0xFF2B1F42),
      fgDark: Color(0xFFDCCBFF),
    ),
    // Olive Moss
    CoursePalette(
      bgLight: Color(0xFFF1F6E4),
      fgLight: Color(0xFF3B4F14),
      accent: Color(0xFF6B8E23),
      bgDark: Color(0xFF283318),
      fgDark: Color(0xFFD9EBBA),
    ),
    // Rose Berry
    CoursePalette(
      bgLight: Color(0xFFFCEBF3),
      fgLight: Color(0xFF701D46),
      accent: Color(0xFFC23B7A),
      bgDark: Color(0xFF3B1A2B),
      fgDark: Color(0xFFFFC7E0),
    ),
    // Steel Blue
    CoursePalette(
      bgLight: Color(0xFFEDF2F7),
      fgLight: Color(0xFF23384D),
      accent: Color(0xFF4A6B8A),
      bgDark: Color(0xFF1F2B36),
      fgDark: Color(0xFFC8D9EA),
    ),
    // Burnt Sienna
    CoursePalette(
      bgLight: Color(0xFFFBEFE6),
      fgLight: Color(0xFF693112),
      accent: Color(0xFFC05621),
      bgDark: Color(0xFF382216),
      fgDark: Color(0xFFFFD6BC),
    ),
  ];

  static CoursePalette of(int index) => presets[index.abs() % presets.length];
}

class AppTheme {
  static const Color _seed = Color(0xFF1E5AA8);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.light,
      surface: const Color(0xFFF7F8FA),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF5F7FA),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardTheme(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.black.withValues(alpha: 0.05)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        height: 64,
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
      surface: const Color(0xFF12151C),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0E1117),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0E1117),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardTheme(
        elevation: 0,
        color: const Color(0xFF171C26),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF151922),
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        height: 64,
      ),
    );
  }
}
