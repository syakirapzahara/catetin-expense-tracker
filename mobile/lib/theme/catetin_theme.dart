import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";

/// Warm Sage & Cream design system inspired by the Catetin Figma prototype.
///
/// Design principles:
/// - Calm, airy mobile spacing (never cramped or loud).
/// - Neutral warm surfaces let the pastel donut slices breathe.
/// - Deep forest sage ink instead of harsh pure black.
/// - Gentle dark mode in calming forest greens.
class CatetinColors extends ThemeExtension<CatetinColors> {
  final Color canvas;
  final Color surface;
  final Color heroSurface;
  final Color subtleSurface;
  final Color border;
  final Color ink;
  final Color muted;
  final Color sage;
  final Color sageDark;
  final Color sageSoft;
  final Color terracotta;
  final Color income;
  final Color expense;
  final Color warningBg;
  final Color warningBorder;
  final Color warningIconBg;
  final Color warningText;
  final Color successBg;
  final Color successText;
  final Color navBg;
  final Color navPill;
  final Color navIndicatorText;
  final Color badgeBg;
  final Color badgeText;
  final Color snackbarBg;
  final Color snackbarAction;
  final Color barFill;
  final Color barTrack;
  final Color donutTrack;
  final Color stripeBase;
  final Color stripeLine;

  const CatetinColors({
    required this.canvas,
    required this.surface,
    required this.heroSurface,
    required this.subtleSurface,
    required this.border,
    required this.ink,
    required this.muted,
    required this.sage,
    required this.sageDark,
    required this.sageSoft,
    required this.terracotta,
    required this.income,
    required this.expense,
    required this.warningBg,
    required this.warningBorder,
    required this.warningIconBg,
    required this.warningText,
    required this.successBg,
    required this.successText,
    required this.navBg,
    required this.navPill,
    required this.navIndicatorText,
    required this.badgeBg,
    required this.badgeText,
    required this.snackbarBg,
    required this.snackbarAction,
    required this.barFill,
    required this.barTrack,
    required this.donutTrack,
    required this.stripeBase,
    required this.stripeLine,
  });

  static const light = CatetinColors(
    canvas: Color(0xFFF9FAF5),
    surface: Color(0xFFFFFFFF),
    heroSurface: Color(0xFFF0F3E8),
    subtleSurface: Color(0xFFEAF0E1),
    border: Color(0xFFE5E8DC),
    ink: Color(0xFF344333),
    muted: Color(0xFF73796E),
    sage: Color(0xFF456954),
    sageDark: Color(0xFF355441),
    sageSoft: Color(0xFFE9EFDF),
    terracotta: Color(0xFFA97955),
    income: Color(0xFF456954),
    expense: Color(0xFFA8644E),
    warningBg: Color(0xFFFBF0D9),
    warningBorder: Color(0xFFEADBB9),
    warningIconBg: Color(0xFFF1DFB8),
    warningText: Color(0xFF6B5634),
    successBg: Color(0xFFE6EEDC),
    successText: Color(0xFF4A663C),
    navBg: Color(0xFFFCFDF9),
    navPill: Color(0xFFE9EFDF),
    navIndicatorText: Color(0xFF456954),
    badgeBg: Color(0xFFE9CE89),
    badgeText: Color(0xFF655332),
    snackbarBg: Color(0xFF354E3C),
    snackbarAction: Color(0xFFF3D8A4),
    barFill: Color(0xFF9DB291),
    barTrack: Color(0xFFEEF1E7),
    donutTrack: Color(0xFFE4E9DA),
    stripeBase: Color(0xFFC9CEC6),
    stripeLine: Color(0xFFE6E8DF),
  );

  static const dark = CatetinColors(
    canvas: Color(0xFF1F2B23),
    surface: Color(0xFF2A382E),
    heroSurface: Color(0xFF2E3F32),
    subtleSurface: Color(0xFF334538),
    border: Color(0xFF3F4F43),
    ink: Color(0xFFEEF2E9),
    muted: Color(0xFFB7C2B3),
    sage: Color(0xFF5D876D),
    sageDark: Color(0xFF456954),
    sageSoft: Color(0xFF364A3C),
    terracotta: Color(0xFFD5A07A),
    income: Color(0xFFB2D3B7),
    expense: Color(0xFFEDB6A1),
    warningBg: Color(0xFF3C3422),
    warningBorder: Color(0xFF5B4D30),
    warningIconBg: Color(0xFF4E4229),
    warningText: Color(0xFFF2D9A2),
    successBg: Color(0xFF2D4131),
    successText: Color(0xFFC2DFBA),
    navBg: Color(0xFF26342A),
    navPill: Color(0xFF384C3D),
    navIndicatorText: Color(0xFFC7D9BC),
    badgeBg: Color(0xFFE9CE89),
    badgeText: Color(0xFF4B3D22),
    snackbarBg: Color(0xFF3A5341),
    snackbarAction: Color(0xFFF3D8A4),
    barFill: Color(0xFF8AA87E),
    barTrack: Color(0xFF37473B),
    donutTrack: Color(0xFF39493D),
    stripeBase: Color(0xFF778278),
    stripeLine: Color(0xFF5D685E),
  );

  @override
  CatetinColors copyWith({
    Color? canvas,
    Color? surface,
    Color? heroSurface,
    Color? subtleSurface,
    Color? border,
    Color? ink,
    Color? muted,
    Color? sage,
    Color? sageDark,
    Color? sageSoft,
    Color? terracotta,
    Color? income,
    Color? expense,
    Color? warningBg,
    Color? warningBorder,
    Color? warningIconBg,
    Color? warningText,
    Color? successBg,
    Color? successText,
    Color? navBg,
    Color? navPill,
    Color? navIndicatorText,
    Color? badgeBg,
    Color? badgeText,
    Color? snackbarBg,
    Color? snackbarAction,
    Color? barFill,
    Color? barTrack,
    Color? donutTrack,
    Color? stripeBase,
    Color? stripeLine,
  }) {
    return CatetinColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      heroSurface: heroSurface ?? this.heroSurface,
      subtleSurface: subtleSurface ?? this.subtleSurface,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      sage: sage ?? this.sage,
      sageDark: sageDark ?? this.sageDark,
      sageSoft: sageSoft ?? this.sageSoft,
      terracotta: terracotta ?? this.terracotta,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      warningBg: warningBg ?? this.warningBg,
      warningBorder: warningBorder ?? this.warningBorder,
      warningIconBg: warningIconBg ?? this.warningIconBg,
      warningText: warningText ?? this.warningText,
      successBg: successBg ?? this.successBg,
      successText: successText ?? this.successText,
      navBg: navBg ?? this.navBg,
      navPill: navPill ?? this.navPill,
      navIndicatorText: navIndicatorText ?? this.navIndicatorText,
      badgeBg: badgeBg ?? this.badgeBg,
      badgeText: badgeText ?? this.badgeText,
      snackbarBg: snackbarBg ?? this.snackbarBg,
      snackbarAction: snackbarAction ?? this.snackbarAction,
      barFill: barFill ?? this.barFill,
      barTrack: barTrack ?? this.barTrack,
      donutTrack: donutTrack ?? this.donutTrack,
      stripeBase: stripeBase ?? this.stripeBase,
      stripeLine: stripeLine ?? this.stripeLine,
    );
  }

  @override
  CatetinColors lerp(ThemeExtension<CatetinColors>? other, double t) {
    if (other is! CatetinColors) return this;
    return CatetinColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      heroSurface: Color.lerp(heroSurface, other.heroSurface, t)!,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      sage: Color.lerp(sage, other.sage, t)!,
      sageDark: Color.lerp(sageDark, other.sageDark, t)!,
      sageSoft: Color.lerp(sageSoft, other.sageSoft, t)!,
      terracotta: Color.lerp(terracotta, other.terracotta, t)!,
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      warningIconBg: Color.lerp(warningIconBg, other.warningIconBg, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      successText: Color.lerp(successText, other.successText, t)!,
      navBg: Color.lerp(navBg, other.navBg, t)!,
      navPill: Color.lerp(navPill, other.navPill, t)!,
      navIndicatorText: Color.lerp(navIndicatorText, other.navIndicatorText, t)!,
      badgeBg: Color.lerp(badgeBg, other.badgeBg, t)!,
      badgeText: Color.lerp(badgeText, other.badgeText, t)!,
      snackbarBg: Color.lerp(snackbarBg, other.snackbarBg, t)!,
      snackbarAction: Color.lerp(snackbarAction, other.snackbarAction, t)!,
      barFill: Color.lerp(barFill, other.barFill, t)!,
      barTrack: Color.lerp(barTrack, other.barTrack, t)!,
      donutTrack: Color.lerp(donutTrack, other.donutTrack, t)!,
      stripeBase: Color.lerp(stripeBase, other.stripeBase, t)!,
      stripeLine: Color.lerp(stripeLine, other.stripeLine, t)!,
    );
  }
}

extension CatetinThemeX on BuildContext {
  CatetinColors get colors => Theme.of(this).extension<CatetinColors>()!;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

class CatetinTheme {
  static TextStyle display({
    double size = 24,
    FontWeight weight = FontWeight.w800,
    Color? color,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.manrope(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static ThemeData light() => _build(Brightness.light, CatetinColors.light);
  static ThemeData dark() => _build(Brightness.dark, CatetinColors.dark);

  static ThemeData _build(Brightness brightness, CatetinColors c) {
    final baseText = GoogleFonts.dmSansTextTheme(
      ThemeData(brightness: brightness).textTheme,
    ).apply(bodyColor: c.ink, displayColor: c.ink);

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.sage,
      onPrimary: Colors.white,
      secondary: c.terracotta,
      onSecondary: Colors.white,
      error: c.expense,
      onError: Colors.white,
      surface: c.surface,
      onSurface: c.ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.canvas,
      textTheme: baseText.copyWith(
        headlineMedium: display(size: 26, weight: FontWeight.w800, color: c.ink, letterSpacing: -0.8),
        headlineSmall: display(size: 22, weight: FontWeight.w700, color: c.ink, letterSpacing: -0.5),
        titleLarge: display(size: 18, weight: FontWeight.w700, color: c.ink, letterSpacing: -0.3),
        titleMedium: display(size: 16, weight: FontWeight.w700, color: c.ink, letterSpacing: -0.2),
        bodyLarge: baseText.bodyLarge?.copyWith(fontSize: 15, height: 1.5, color: c.ink),
        bodyMedium: baseText.bodyMedium?.copyWith(fontSize: 14, height: 1.45, color: c.ink),
        bodySmall: baseText.bodySmall?.copyWith(fontSize: 12.5, height: 1.4, color: c.muted),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: TextStyle(color: c.muted.withValues(alpha: 0.8), fontSize: 14.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c.sage, width: 1.6),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return c.muted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.sage;
          return c.border;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.sage;
          return Colors.transparent;
        }),
        side: BorderSide(color: c.border, width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      extensions: [c],
    );
  }
}
