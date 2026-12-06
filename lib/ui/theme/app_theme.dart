import 'package:flutter/material.dart';

/// Curated matte Morandi pastel bubble palette (zero neon, zero artificial glows).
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
    // Soft Sky Slate
    CoursePalette(
      bgLight: Color(0xFFE3EEF9),
      fgLight: Color(0xFF1E4268),
      accent: Color(0xFF4A86C8),
      bgDark: Color(0xFF1F2C3A),
      fgDark: Color(0xFFC7DFF7),
    ),
    // Muted Sage
    CoursePalette(
      bgLight: Color(0xFFE1F0E8),
      fgLight: Color(0xFF1C4A36),
      accent: Color(0xFF3E9670),
      bgDark: Color(0xFF1F2F28),
      fgDark: Color(0xFFC2E6D4),
    ),
    // Warm Apricot
    CoursePalette(
      bgLight: Color(0xFFF8EADB),
      fgLight: Color(0xFF6D3B15),
      accent: Color(0xFFD17C3A),
      bgDark: Color(0xFF33271E),
      fgDark: Color(0xFFF1D3B6),
    ),
    // Soft Lavender
    CoursePalette(
      bgLight: Color(0xFFECE7F8),
      fgLight: Color(0xFF442E73),
      accent: Color(0xFF7E63BA),
      bgDark: Color(0xFF292436),
      fgDark: Color(0xFFD8CEF2),
    ),
    // Dusty Rose
    CoursePalette(
      bgLight: Color(0xFFF7E4E7),
      fgLight: Color(0xFF732736),
      accent: Color(0xFFC85A6F),
      bgDark: Color(0xFF352226),
      fgDark: Color(0xFFF0C8CF),
    ),
    // Seafoam Mist
    CoursePalette(
      bgLight: Color(0xFFE1F2F2),
      fgLight: Color(0xFF1A4B4E),
      accent: Color(0xFF388E94),
      bgDark: Color(0xFF1D2F30),
      fgDark: Color(0xFFBFE4E6),
    ),
    // Soft Olive
    CoursePalette(
      bgLight: Color(0xFFEDF1E0),
      fgLight: Color(0xFF3E4B1D),
      accent: Color(0xFF7A913C),
      bgDark: Color(0xFF2A2F1E),
      fgDark: Color(0xFFDCE4BF),
    ),
    // Muted Berry
    CoursePalette(
      bgLight: Color(0xFFF4E4EE),
      fgLight: Color(0xFF68274E),
      accent: Color(0xFFB45B92),
      bgDark: Color(0xFF33212D),
      fgDark: Color(0xFFECC6DE),
    ),
    // Warm Sand
    CoursePalette(
      bgLight: Color(0xFFF4EFE4),
      fgLight: Color(0xFF5A4824),
      accent: Color(0xFFB39452),
      bgDark: Color(0xFF302B20),
      fgDark: Color(0xFFE8DEC4),
    ),
    // Cool Pewter
    CoursePalette(
      bgLight: Color(0xFFE8ECF2),
      fgLight: Color(0xFF2E3D52),
      accent: Color(0xFF637A99),
      bgDark: Color(0xFF242A33),
      fgDark: Color(0xFFCED8E6),
    ),
  ];

  static CoursePalette of(int index) => presets[index.abs() % presets.length];
}

class AppColors {
  // Warm paper (light) & calm neutral charcoal (dark)
  static const Color lightBg = Color(0xFFF7F6F2);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFEEEDE7);
  static const Color lightInk = Color(0xFF18181B);
  static const Color lightInk2 = Color(0xFF52525B);
  static const Color lightInk3 = Color(0xFF8C8C94);
  static const Color lightAccent = Color(0xFFD95D39);
  static const Color lightAccentSoft = Color(0xFFF9EBE6);

  static const Color darkBg = Color(0xFF131314);
  static const Color darkSurface = Color(0xFF1C1C1E);
  static const Color darkSurfaceAlt = Color(0xFF262629);
  static const Color darkInk = Color(0xFFF4F4F5);
  static const Color darkInk2 = Color(0xFFA1A1AA);
  static const Color darkInk3 = Color(0xFF71717A);
  static const Color darkAccent = Color(0xFFE57353);
  static const Color darkAccentSoft = Color(0x2AE57353);

  static Color accent(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkAccent : lightAccent;

  static Color accentSoft(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkAccentSoft
          : lightAccentSoft;

  static Color surfaceAlt(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkSurfaceAlt
          : lightSurfaceAlt;

  static Color hairline(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.08)
          : const Color(0xFF18181B).withValues(alpha: 0.07);
}

class AppTheme {
  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: AppColors.lightInk,
      onPrimary: Colors.white,
      primaryContainer: AppColors.lightAccentSoft,
      onPrimaryContainer: AppColors.lightAccent,
      secondary: AppColors.lightAccent,
      onSecondary: Colors.white,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightInk,
      onSurfaceVariant: AppColors.lightInk2,
      outlineVariant: Color(0x1418181B),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.lightBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightBg,
        foregroundColor: AppColors.lightInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardTheme(
        elevation: 0,
        color: AppColors.lightSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: const Color(0xFF18181B).withValues(alpha: 0.07),
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.lightSurfaceAlt,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? AppColors.lightInk : AppColors.lightInk3,
          );
        }),
      ),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: AppColors.darkInk,
      onPrimary: AppColors.darkBg,
      primaryContainer: AppColors.darkAccentSoft,
      onPrimaryContainer: AppColors.darkAccent,
      secondary: AppColors.darkAccent,
      onSecondary: Colors.white,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkInk,
      onSurfaceVariant: AppColors.darkInk2,
      outlineVariant: Color(0x16FFFFFF),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.darkBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBg,
        foregroundColor: AppColors.darkInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardTheme(
        elevation: 0,
        color: AppColors.darkSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF18181A),
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.darkSurfaceAlt,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? AppColors.darkInk : AppColors.darkInk3,
          );
        }),
      ),
    );
  }
}
