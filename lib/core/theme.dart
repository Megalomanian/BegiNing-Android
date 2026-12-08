import 'package:material_ui/material_ui.dart';

class BegiNingColors {
  BegiNingColors._();

  static const Color lightCanvas = Color(0xFFFAF9F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSubtle = Color(0xFFF3F0E7);
  static const Color lightBorder = Color(0xFFE6E3D8);
  static const Color lightBorderStrong = Color(0xFFD5D0C3);
  static const Color lightTextPrimary = Color(0xFF141413);
  static const Color lightTextSecondary = Color(0xFF5D5B53);
  static const Color lightTextMuted = Color(0xFF8C897E);

  static const Color darkCanvas = Color(0xFF1B1A17);
  static const Color darkSurface = Color(0xFF252420);
  static const Color darkSubtle = Color(0xFF2F2E29);
  static const Color darkBorder = Color(0xFF383630);
  static const Color darkBorderStrong = Color(0xFF4A473F);
  static const Color darkTextPrimary = Color(0xFFEEECE3);
  static const Color darkTextSecondary = Color(0xFFB2AFA4);
  static const Color darkTextMuted = Color(0xFF7F7C72);

  static const Color accent = Color(0xFFD97757);
  static const Color accentSoftLight = Color(0xFFFBF0EB);
  static const Color accentSoftDark = Color(0x2BD97757);
  static const Color lineSecondaryLight = Color(0xFF3B6B8C);
  static const Color lineSecondaryDark = Color(0xFF7AB0D6);

  static const Color okLight = Color(0xFF2D6E4E);
  static const Color okBgLight = Color(0xFFEBF4EE);
  static const Color okDark = Color(0xFF64B687);
  static const Color okBgDark = Color(0x2664B687);

  static const Color warnLight = Color(0xFF9B5C14);
  static const Color warnBgLight = Color(0xFFFDF4E6);
  static const Color warnDark = Color(0xFFE2A559);
  static const Color warnBgDark = Color(0x26E2A559);

  static const Color dangerLight = Color(0xFFB84233);
  static const Color dangerBgLight = Color(0xFFFCEEEB);
  static const Color dangerDark = Color(0xFFE5786B);
  static const Color dangerBgDark = Color(0x29E5786B);

  static const List<CoursePalette> coursePalettesLight = [
    CoursePalette(
      bg: Color(0xFFFBF0EB),
      fg: Color(0xFF9E472A),
      top: Color(0xFFD97757),
    ),
    CoursePalette(
      bg: Color(0xFFECF4EF),
      fg: Color(0xFF265D41),
      top: Color(0xFF4A8B68),
    ),
    CoursePalette(
      bg: Color(0xFFEEF2F8),
      fg: Color(0xFF314E76),
      top: Color(0xFF587BA8),
    ),
    CoursePalette(
      bg: Color(0xFFF7F1E3),
      fg: Color(0xFF7C5816),
      top: Color(0xFFC6963E),
    ),
    CoursePalette(
      bg: Color(0xFFF4EEF6),
      fg: Color(0xFF613B70),
      top: Color(0xFF9668A8),
    ),
    CoursePalette(
      bg: Color(0xFFEBF4F4),
      fg: Color(0xFF235D63),
      top: Color(0xFF4B9299),
    ),
  ];

  static const List<CoursePalette> coursePalettesDark = [
    CoursePalette(
      bg: Color(0x3DD97757),
      fg: Color(0xFFF5B8A2),
      top: Color(0xFFD97757),
    ),
    CoursePalette(
      bg: Color(0x384EA375),
      fg: Color(0xFFA6DFC0),
      top: Color(0xFF4A8B68),
    ),
    CoursePalette(
      bg: Color(0x3D628CC5),
      fg: Color(0xFFB4CEF0),
      top: Color(0xFF587BA8),
    ),
    CoursePalette(
      bg: Color(0x38D2A24C),
      fg: Color(0xFFF0CF92),
      top: Color(0xFFC6963E),
    ),
    CoursePalette(
      bg: Color(0x3DA777BD),
      fg: Color(0xFFDEC0EC),
      top: Color(0xFF9668A8),
    ),
    CoursePalette(
      bg: Color(0x3D54A8B0),
      fg: Color(0xFFA8E1E6),
      top: Color(0xFF4B9299),
    ),
  ];
}

class CoursePalette {
  const CoursePalette({required this.bg, required this.fg, required this.top});

  final Color bg;
  final Color fg;
  final Color top;
}

class BegiNingTheme {
  BegiNingTheme._();

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: BegiNingColors.lightCanvas,
      colorScheme: const ColorScheme.light(
        primary: BegiNingColors.accent,
        onPrimary: Colors.white,
        secondary: BegiNingColors.lineSecondaryLight,
        surface: BegiNingColors.lightSurface,
        onSurface: BegiNingColors.lightTextPrimary,
        error: BegiNingColors.dangerLight,
      ),
      dividerColor: BegiNingColors.lightBorder,
      cardTheme: CardThemeData(
        color: BegiNingColors.lightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: BegiNingColors.lightBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BegiNingColors.lightCanvas,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BegiNingColors.lightBorderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BegiNingColors.lightBorderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: BegiNingColors.accent,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: BegiNingColors.darkCanvas,
      colorScheme: const ColorScheme.dark(
        primary: BegiNingColors.accent,
        onPrimary: Colors.white,
        secondary: BegiNingColors.lineSecondaryDark,
        surface: BegiNingColors.darkSurface,
        onSurface: BegiNingColors.darkTextPrimary,
        error: BegiNingColors.dangerDark,
      ),
      dividerColor: BegiNingColors.darkBorder,
      cardTheme: CardThemeData(
        color: BegiNingColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: BegiNingColors.darkBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BegiNingColors.darkCanvas,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BegiNingColors.darkBorderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BegiNingColors.darkBorderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: BegiNingColors.accent,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

extension ThemeContextExt on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get canvasColor =>
      isDark ? BegiNingColors.darkCanvas : BegiNingColors.lightCanvas;
  Color get surfaceColor =>
      isDark ? BegiNingColors.darkSurface : BegiNingColors.lightSurface;
  Color get subtleColor =>
      isDark ? BegiNingColors.darkSubtle : BegiNingColors.lightSubtle;
  Color get elevatedColor =>
      isDark ? const Color(0xE01B1A17) : const Color(0xE0FAF9F5);
  Color get borderColor =>
      isDark ? BegiNingColors.darkBorder : BegiNingColors.lightBorder;
  Color get borderStrongColor => isDark
      ? BegiNingColors.darkBorderStrong
      : BegiNingColors.lightBorderStrong;
  Color get textPrimary =>
      isDark ? BegiNingColors.darkTextPrimary : BegiNingColors.lightTextPrimary;
  Color get textSecondary => isDark
      ? BegiNingColors.darkTextSecondary
      : BegiNingColors.lightTextSecondary;
  Color get textMuted =>
      isDark ? BegiNingColors.darkTextMuted : BegiNingColors.lightTextMuted;
  Color get accentSoft =>
      isDark ? BegiNingColors.accentSoftDark : BegiNingColors.accentSoftLight;
  Color get lineSecondary => isDark
      ? BegiNingColors.lineSecondaryDark
      : BegiNingColors.lineSecondaryLight;
  Color get okColor => isDark ? BegiNingColors.okDark : BegiNingColors.okLight;
  Color get okBgColor =>
      isDark ? BegiNingColors.okBgDark : BegiNingColors.okBgLight;
  Color get warnColor =>
      isDark ? BegiNingColors.warnDark : BegiNingColors.warnLight;
  Color get warnBgColor =>
      isDark ? BegiNingColors.warnBgDark : BegiNingColors.warnBgLight;
  Color get dangerColor =>
      isDark ? BegiNingColors.dangerDark : BegiNingColors.dangerLight;
  Color get dangerBgColor =>
      isDark ? BegiNingColors.dangerBgDark : BegiNingColors.dangerBgLight;
  List<CoursePalette> get coursePalettes => isDark
      ? BegiNingColors.coursePalettesDark
      : BegiNingColors.coursePalettesLight;

  TextStyle serifStyle({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: 'serif',
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textPrimary,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
