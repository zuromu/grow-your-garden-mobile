import 'package:material_ui/material_ui.dart';

/// Colors from the Figma Mobile Kit. Use these instead of hex codes
/// so every module looks the same.
class AppColors {
  static const brand = Color(0xFF17653B);
  static const page = Color(0xFFEEF0EA);
  static const brandSoft = Color(0xFFBEFFB8);
  static const brandTint = Color(0xFFE8F7DF);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF17241B);
  static const inkSoft = Color(0xFF536057);
  static const line = Color(0xFFC1C8C1);
  static const danger = Color(0xFFE65E68);
  static const textMuted = Color(0xFF9AACA2);
  static const textDanger = Color(0xFFC9343F);
  static const butter = Color(0xFFF5E5A8);
  static const pink = Color(0xFFFFB8B9);
  static const scrim = Color(0x660F1712);
  static const bgPage = page;
  static const borderSubtle = line;
  static const borderStrong = ink;
  static const textPrimary = ink;
  static const textSecondary = inkSoft;
  static const brandStrong = brand;
  static const inverse = ink;
}

/// Fonts from the Figma Mobile Kit. The font files live in assets/fonts (see pubspec.yaml).
/// Until they are there Flutter falls back to its default font, so nothing breaks.
const titleFont = 'DMSerifDisplay';
const bodyFont = 'NunitoSans';

class AppText {
  static TextStyle _n(double s, FontWeight w, double h, Color c) =>
      TextStyle(fontFamily: bodyFont, fontSize: s, fontWeight: w, height: h, color: c);
  static TextStyle _s(double s, double h, Color c) =>
      TextStyle(fontFamily: titleFont, fontSize: s, height: h, color: c);

  static final display = _s(40, 1.10, AppColors.ink);
  static final heading = _s(20, 1.30, AppColors.ink);
  static final title = _n(17, FontWeight.w700, 1.29, AppColors.ink);
  static final label = _n(14, FontWeight.w700, 1.29, AppColors.ink);
  static final button = _n(16, FontWeight.w700, 1.25, AppColors.ink);
  static final body = _n(14, FontWeight.w400, 1.43, AppColors.inkSoft);
  static final bodyLg = _n(16, FontWeight.w400, 1.50, AppColors.inkSoft);
  static final caption = _n(12, FontWeight.w600, 1.33, AppColors.inkSoft);
}

ThemeData buildAppTheme() {
  final base = ThemeData(useMaterial3: true, fontFamily: bodyFont);
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: const TextStyle(fontFamily: titleFont, fontSize: 32, height: 1.2, color: AppColors.ink),
      titleLarge: const TextStyle(fontFamily: titleFont, fontSize: 24, height: 1.25, color: AppColors.ink),
      titleMedium: const TextStyle(fontFamily: titleFont, fontSize: 20, height: 1.3, color: AppColors.ink),
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.brand,
      primary: AppColors.brand,
      surface: AppColors.surface,
      error: AppColors.danger,
    ),
    scaffoldBackgroundColor: AppColors.page,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.page,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: titleFont, fontSize: 32, color: AppColors.ink),
    ),
    // One page transition for every module: the new page fades in and slides up a little
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
    }),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.brandSoft,
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontFamily: bodyFont,
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
            color: AppColors.ink,
          )),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: const StadiumBorder()),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
    ),
    // AM/PM would use the serif title style by default
    timePickerTheme: const TimePickerThemeData(
      dayPeriodTextStyle: TextStyle(fontFamily: bodyFont, fontSize: 16, fontWeight: FontWeight.w700),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.line),
      ),
    ),
    // Figma motion spec: snackbars float above the tab or bottom bar
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    // Sheets: white, top corners 28, scrim #0F1712 at 40%
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: Color(0x660F1712),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
  );
}