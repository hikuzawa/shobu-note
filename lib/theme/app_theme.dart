import 'package:flutter/material.dart';

class ShobuColors extends ThemeExtension<ShobuColors> {
  const ShobuColors({
    required this.background,
    required this.card,
    required this.border,
    required this.primary,
    required this.win,
    required this.winSoft,
    required this.loss,
    required this.lossSoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.chipBg,
    required this.navBg,
  });

  final Color background;
  final Color card;
  final Color border;
  final Color primary;
  final Color win;
  final Color winSoft;
  final Color loss;
  final Color lossSoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color chipBg;
  final Color navBg;

  static const ShobuColors light = ShobuColors(
    background: Color(0xFFF7F8FA),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFE5E7EB),
    primary: Color(0xFF1E3A5F),
    win: Color(0xFF1F7A5C),
    winSoft: Color(0xFFE7F4EE),
    loss: Color(0xFFC85A32),
    lossSoft: Color(0xFFFBEDE7),
    textPrimary: Color(0xFF111827),
    textSecondary: Color(0xFF6B7280),
    chipBg: Color(0xFFF1F3F6),
    navBg: Color(0xFFFFFFFF),
  );

  static const ShobuColors dark = ShobuColors(
    background: Color(0xFF0F141C),
    card: Color(0xFF18202B),
    border: Color(0xFF283344),
    primary: Color(0xFF4F83C2),
    win: Color(0xFF34B387),
    winSoft: Color(0xFF143129),
    loss: Color(0xFFE07850),
    lossSoft: Color(0xFF34201A),
    textPrimary: Color(0xFFF3F4F6),
    textSecondary: Color(0xFF9CA3AF),
    chipBg: Color(0xFF222D3D),
    navBg: Color(0xFF131922),
  );

  static ShobuColors of(BuildContext context) =>
      Theme.of(context).extension<ShobuColors>() ?? light;

  @override
  ShobuColors copyWith({
    Color? background,
    Color? card,
    Color? border,
    Color? primary,
    Color? win,
    Color? winSoft,
    Color? loss,
    Color? lossSoft,
    Color? textPrimary,
    Color? textSecondary,
    Color? chipBg,
    Color? navBg,
  }) =>
      ShobuColors(
        background: background ?? this.background,
        card: card ?? this.card,
        border: border ?? this.border,
        primary: primary ?? this.primary,
        win: win ?? this.win,
        winSoft: winSoft ?? this.winSoft,
        loss: loss ?? this.loss,
        lossSoft: lossSoft ?? this.lossSoft,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        chipBg: chipBg ?? this.chipBg,
        navBg: navBg ?? this.navBg,
      );

  @override
  ShobuColors lerp(ThemeExtension<ShobuColors>? other, double t) {
    if (other is! ShobuColors) return this;
    return ShobuColors(
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      win: Color.lerp(win, other.win, t)!,
      winSoft: Color.lerp(winSoft, other.winSoft, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      lossSoft: Color.lerp(lossSoft, other.lossSoft, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      chipBg: Color.lerp(chipBg, other.chipBg, t)!,
      navBg: Color.lerp(navBg, other.navBg, t)!,
    );
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData buildLight() => _build(Brightness.light, ShobuColors.light);

  static ThemeData buildDark() => _build(Brightness.dark, ShobuColors.dark);

  static ThemeData _build(Brightness brightness, ShobuColors c) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: Colors.white,
      secondary: c.win,
      onSecondary: Colors.white,
      error: c.loss,
      onError: Colors.white,
      surface: c.card,
      onSurface: c.textPrimary,
      outline: c.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: c.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: c.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.card,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        hintStyle: TextStyle(color: c.textSecondary, fontSize: 13.5),
        labelStyle: TextStyle(color: c.textSecondary, fontSize: 12.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.navBg,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.primary.withValues(alpha: isDark ? 0.22 : 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? c.primary : c.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? c.primary : c.textSecondary,
          );
        }),
      ),
    );
  }
}
