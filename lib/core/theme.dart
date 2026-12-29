import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Ranglar logodan olingan: tungi lojuvard, metall oltin, fil suyagi rangli yozuv.
@immutable
class JohaColors extends ThemeExtension<JohaColors> {
  const JohaColors({
    required this.bg,
    required this.dusk,
    required this.surface,
    required this.raised,
    required this.line,
    required this.ink,
    required this.ink2,
    required this.gold,
    required this.goldInk,
    required this.good,
    required this.bad,
  });

  final Color bg;

  /// Yoy tashqarisidagi ochroq lojuvard.
  final Color dusk;
  final Color surface;
  final Color raised;
  final Color line;
  final Color ink;
  final Color ink2;

  /// Toʻldirish uchun oltin; ustidagi yozuv har doim `night`.
  final Color gold;

  /// Matn va belgilar uchun oltin: fonda oʻqiladigan darajada.
  final Color goldInk;
  final Color good;
  final Color bad;

  static const night = Color(0xFF050B24);
  static const ivory = Color(0xFFF4EFE6);
  static const goldRamp = [Color(0xFFF6DDA6), Color(0xFFDDAE63), Color(0xFFB07C38)];

  static const dark = JohaColors(
    bg: Color(0xFF050B24),
    dusk: Color(0xFF101A44),
    surface: Color(0xFF0E1739),
    raised: Color(0xFF19244F),
    line: Color(0xFF243060),
    ink: ivory,
    ink2: Color(0xFFA7B0D0),
    gold: Color(0xFFE3B469),
    goldInk: Color(0xFFE9C07C),
    good: Color(0xFF63CFA2),
    bad: Color(0xFFFF8F7A),
  );

  static const light = JohaColors(
    bg: Color(0xFFEDF0F8),
    dusk: Color(0xFFDDE3F2),
    surface: Color(0xFFFFFFFF),
    raised: Color(0xFFE6EAF6),
    line: Color(0xFFD5DBEC),
    ink: Color(0xFF0A1236),
    ink2: Color(0xFF515C84),
    gold: Color(0xFFE0B062),
    goldInk: Color(0xFF835713),
    good: Color(0xFF0E7A4F),
    bad: Color(0xFFB93A22),
  );

  @override
  JohaColors copyWith() => this;

  @override
  JohaColors lerp(JohaColors? o, double t) {
    if (o == null) return this;
    Color f(Color a, Color b) => Color.lerp(a, b, t)!;
    return JohaColors(
      bg: f(bg, o.bg),
      dusk: f(dusk, o.dusk),
      surface: f(surface, o.surface),
      raised: f(raised, o.raised),
      line: f(line, o.line),
      ink: f(ink, o.ink),
      ink2: f(ink2, o.ink2),
      gold: f(gold, o.gold),
      goldInk: f(goldInk, o.goldInk),
      good: f(good, o.good),
      bad: f(bad, o.bad),
    );
  }
}

extension ThemeX on BuildContext {
  JohaColors get c => Theme.of(this).extension<JohaColors>()!;
  TextTheme get t => Theme.of(this).textTheme;
  bool get calm => MediaQuery.disableAnimationsOf(this);
}

/// Logodagi kesim: ikki qarama-qarshi burchak yumaloq, qolgan ikkitasi oʻtkir.
BorderRadius leaf(double r) => BorderRadius.only(
  topLeft: Radius.circular(r),
  bottomRight: Radius.circular(r),
  topRight: Radius.circular(r * .25),
  bottomLeft: Radius.circular(r * .25),
);

const _tnum = [FontFeature.tabularFigures()];

/// Summalar va sarlavhalar uchun keng yozuv, logodagi JOHA soʻziga ohangdosh.
TextStyle wide(double size, {Color? color, FontWeight weight = FontWeight.w500}) => TextStyle(
  fontFamily: 'Unbounded',
  fontSize: size,
  fontWeight: weight,
  height: 1.2,
  letterSpacing: -size * .025,
  color: color,
  fontFeatures: _tnum,
);

ThemeData johaTheme(JohaColors c, Brightness b) {
  TextStyle s(double size, FontWeight w, {double h = 1.35, Color? color}) => TextStyle(
    fontFamily: 'Onest',
    fontSize: size,
    fontWeight: w,
    height: h,
    color: color ?? c.ink,
    fontFeatures: _tnum,
  );
  final text = TextTheme(
    displaySmall: wide(30, color: c.ink),
    headlineSmall: wide(21, color: c.ink),
    titleLarge: s(19, FontWeight.w600, h: 1.25),
    titleMedium: s(16, FontWeight.w600, h: 1.3),
    bodyLarge: s(16, FontWeight.w400),
    bodyMedium: s(14.5, FontWeight.w400),
    bodySmall: s(13, FontWeight.w400, color: c.ink2),
    labelLarge: s(16, FontWeight.w600, h: 1.2),
    labelMedium: s(13, FontWeight.w500, h: 1.2),
    labelSmall: s(12, FontWeight.w500, h: 1.2, color: c.ink2),
  );
  final dark = b == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    scaffoldBackgroundColor: c.bg,
    fontFamily: 'Onest',
    textTheme: text,
    splashFactory: InkSparkle.splashFactory,
    colorScheme: ColorScheme(
      brightness: b,
      primary: c.gold,
      onPrimary: JohaColors.night,
      secondary: c.raised,
      onSecondary: c.ink,
      error: c.bad,
      onError: c.bg,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.ink2,
      outline: c.line,
      outlineVariant: c.line,
      surfaceContainerHighest: c.raised,
    ),
    extensions: [c],
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: c.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 4,
      titleTextStyle: text.titleLarge,
      systemOverlayStyle: overlayStyle(dark),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      modalBackgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? JohaColors.night : c.ink2,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.gold : c.raised,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.gold : c.line,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: c.gold,
      inactiveTrackColor: c.raised,
      thumbColor: c.gold,
      overlayColor: c.gold.withValues(alpha: .15),
      trackHeight: 5,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.goldInk,
      selectionColor: c.gold.withValues(alpha: .3),
      selectionHandleColor: c.gold,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.goldInk),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        ...const PageTransitionsTheme().builders,
        TargetPlatform.android: const FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}

SystemUiOverlayStyle overlayStyle(bool dark) => SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarContrastEnforced: false,
  statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
  systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
  statusBarBrightness: dark ? Brightness.dark : Brightness.light,
);
