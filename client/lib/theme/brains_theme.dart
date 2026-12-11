import 'package:material_ui/material_ui.dart';

class BrainsColors {
  const BrainsColors._();

  static const bg = Color(0xFF100E0C);
  static const bgTop = Color(0xFF221C16);
  static const surface = Color(0xFF1C1814);
  static const surface2 = Color(0xFF26211C);
  static const line = Color(0xFF3A332C);
  static const cream = Color(0xFFF6F1E7);
  static const muted = Color(0xFFB7AA9A);
  static const gold = Color(0xFFF0C27A);
  static const goldDeep = Color(0xFFC9842A);
  static const ink = Color(0xFF1A1208);
  static const coral = Color(0xFFE07A5F);
  static const moss = Color(0xFF8FBF9F);
}

TextStyle syne(
  double size,
  FontWeight weight,
  Color color, {
  double height = 1.15,
  double letterSpacing = 0,
}) {
  return TextStyle(
    fontFamily: 'Syne',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

TextStyle outfit(
  double size,
  FontWeight weight,
  Color color, {
  double height = 1.4,
  double letterSpacing = 0,
}) {
  return TextStyle(
    fontFamily: 'Outfit',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

ThemeData brainsTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: BrainsColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: BrainsColors.gold,
      onPrimary: BrainsColors.ink,
      secondary: BrainsColors.goldDeep,
      onSecondary: BrainsColors.ink,
      surface: BrainsColors.surface,
      onSurface: BrainsColors.cream,
      error: BrainsColors.coral,
      onError: BrainsColors.ink,
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: 'Outfit',
      bodyColor: BrainsColors.cream,
      displayColor: BrainsColors.cream,
    ),
    splashFactory: NoSplash.splashFactory,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: BrainsColors.surface2,
      contentTextStyle: outfit(14, FontWeight.w500, BrainsColors.cream),
      behavior: SnackBarBehavior.floating,
    ),
    iconTheme: const IconThemeData(color: BrainsColors.cream),
  );
}
