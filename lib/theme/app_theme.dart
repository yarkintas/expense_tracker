import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Color background;
  final Color card;
  final Color raised;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color heroBackground;
  final Color heroText;
  final Color heroMuted;
  final Color heroIncome;
  final Color heroExpense;
  final Color accent;
  final Color onAccent;
  final Color income;
  final Color expense;
  final Color warning;
  final Color chartIncome;
  final Color chartExpense;

  const AppPalette({
    required this.background,
    required this.card,
    required this.raised,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.heroBackground,
    required this.heroText,
    required this.heroMuted,
    required this.heroIncome,
    required this.heroExpense,
    required this.accent,
    required this.onAccent,
    required this.income,
    required this.expense,
    required this.warning,
    required this.chartIncome,
    required this.chartExpense,
  });

  static const AppPalette light = AppPalette(
    background: Color(0xFFF6F7F5),
    card: Color(0xFFFFFFFF),
    raised: Color(0xFFEEF0EC),
    border: Color(0x17141D18),
    textPrimary: Color(0xFF141D18),
    textSecondary: Color(0xFF4F5D55),
    textMuted: Color(0xFF6E7B73),
    heroBackground: Color(0xFF183A2F),
    heroText: Color(0xFFF7FAF8),
    heroMuted: Color(0xFFB6CFC5),
    heroIncome: Color(0xFF6EE7B7),
    heroExpense: Color(0xFFFCA5A5),
    accent: Color(0xFF1E5643),
    onAccent: Color(0xFFFFFFFF),
    income: Color(0xFF15803D),
    expense: Color(0xFFC83232),
    warning: Color(0xFFD97706),
    chartIncome: Color(0xFF1E7A4C),
    chartExpense: Color(0xFFD64545),
  );

  static const AppPalette dark = AppPalette(
    background: Color(0xFF111513),
    card: Color(0xFF181D1A),
    raised: Color(0xFF222925),
    border: Color(0x17ECF2EE),
    textPrimary: Color(0xFFECF2EE),
    textSecondary: Color(0xFF9EABA3),
    textMuted: Color(0xFF7B8981),
    heroBackground: Color(0xFF1A342B),
    heroText: Color(0xFFF4FAF6),
    heroMuted: Color(0xFFA6C4B8),
    heroIncome: Color(0xFF6EE7B7),
    heroExpense: Color(0xFFFCA5A5),
    accent: Color(0xFF3DA67E),
    onAccent: Color(0xFF0A1A14),
    income: Color(0xFF4CC38A),
    expense: Color(0xFFF06A6A),
    warning: Color(0xFFF59E0B),
    chartIncome: Color(0xFF4CC38A),
    chartExpense: Color(0xFFF06A6A),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? card,
    Color? raised,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? heroBackground,
    Color? heroText,
    Color? heroMuted,
    Color? heroIncome,
    Color? heroExpense,
    Color? accent,
    Color? onAccent,
    Color? income,
    Color? expense,
    Color? warning,
    Color? chartIncome,
    Color? chartExpense,
  }) {
    return AppPalette(
      background: background ?? this.background,
      card: card ?? this.card,
      raised: raised ?? this.raised,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      heroBackground: heroBackground ?? this.heroBackground,
      heroText: heroText ?? this.heroText,
      heroMuted: heroMuted ?? this.heroMuted,
      heroIncome: heroIncome ?? this.heroIncome,
      heroExpense: heroExpense ?? this.heroExpense,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      warning: warning ?? this.warning,
      chartIncome: chartIncome ?? this.chartIncome,
      chartExpense: chartExpense ?? this.chartExpense,
    );
  }

  @override
  AppPalette lerp(covariant ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t) ?? background,
      card: Color.lerp(card, other.card, t) ?? card,
      raised: Color.lerp(raised, other.raised, t) ?? raised,
      border: Color.lerp(border, other.border, t) ?? border,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      heroBackground:
          Color.lerp(heroBackground, other.heroBackground, t) ?? heroBackground,
      heroText: Color.lerp(heroText, other.heroText, t) ?? heroText,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t) ?? heroMuted,
      heroIncome: Color.lerp(heroIncome, other.heroIncome, t) ?? heroIncome,
      heroExpense: Color.lerp(heroExpense, other.heroExpense, t) ?? heroExpense,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      onAccent: Color.lerp(onAccent, other.onAccent, t) ?? onAccent,
      income: Color.lerp(income, other.income, t) ?? income,
      expense: Color.lerp(expense, other.expense, t) ?? expense,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      chartIncome: Color.lerp(chartIncome, other.chartIncome, t) ?? chartIncome,
      chartExpense:
          Color.lerp(chartExpense, other.chartExpense, t) ?? chartExpense,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette {
    final theme = Theme.of(this);
    return theme.extension<AppPalette>() ??
        (theme.brightness == Brightness.dark
            ? AppPalette.dark
            : AppPalette.light);
  }
}

abstract final class AppTheme {
  static const Color _seedColor = Color(0xFF1E5643);

  static ThemeData get light => _build(
        brightness: Brightness.light,
        palette: AppPalette.light,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        palette: AppPalette.dark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required AppPalette palette,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: brightness,
    ).copyWith(
      primary: palette.accent,
      onPrimary: palette.onAccent,
      surface: palette.card,
      onSurface: palette.textPrimary,
      onSurfaceVariant: palette.textSecondary,
      outlineVariant: palette.border,
      error: palette.expense,
      onError: isDark ? const Color(0xFF1A0A0A) : Colors.white,
    );

    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: palette.card,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      cardColor: palette.card,
      dividerColor: palette.border,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: palette.textPrimary,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: overlayStyle,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: palette.accent.withValues(alpha: isDark ? 0.22 : 0.12),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: palette.accent);
          }
          return IconThemeData(color: palette.textMuted);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              color: palette.accent,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            );
          }
          return TextStyle(
            color: palette.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.accent,
        foregroundColor: palette.onAccent,
        elevation: isDark ? 0 : 2,
        focusElevation: isDark ? 0 : 3,
        hoverElevation: isDark ? 0 : 3,
        highlightElevation: isDark ? 0 : 2,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.accent,
          foregroundColor: palette.onAccent,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.accent.withValues(alpha: isDark ? 0.22 : 0.12);
            }
            return Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.accent;
            }
            return palette.textSecondary;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: palette.border)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.card,
        selectedColor: palette.accent.withValues(alpha: isDark ? 0.22 : 0.12),
        side: BorderSide(color: palette.border),
        labelStyle: TextStyle(color: palette.textSecondary, fontSize: 13),
        secondaryLabelStyle: TextStyle(
          color: palette.accent,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        checkmarkColor: palette.accent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? palette.raised : palette.heroBackground,
        contentTextStyle: TextStyle(
          color: isDark ? palette.textPrimary : palette.heroText,
        ),
        actionTextColor: palette.heroIncome,
      ),
      extensions: [palette],
    );
  }
}
