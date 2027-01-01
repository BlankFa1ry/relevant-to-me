import 'package:flutter/material.dart';

/// 「与我有关」视觉：暖纸底色 + 墨绿主色 + 琥珀强调，克制的阅读气质。
class AppColors {
  static const brand = Color(0xFF2E6B5E);
  static const brandLight = Color(0xFF4C8F80);
  static const brandSoft = Color(0xFFDCEAE5);
  static const accent = Color(0xFFC2783C);
  static const accentSoft = Color(0xFFF6E7D7);
  static const paper = Color(0xFFF6F3EC);
  static const card = Color(0xFFFFFEFA);
  static const ink = Color(0xFF1F2A26);
  static const inkSoft = Color(0xFF5C6B65);
  static const inkFaint = Color(0xFF8B9893);
  static const line = Color(0xFFE4DFD3);
  static const reviewBlue = Color(0xFF4E6E8E);
  static const reviewSoft = Color(0xFFE2EAF2);
  static const amber = Color(0xFFB26A2C);
  static const amberSoft = Color(0xFFFBEEDD);
  static const danger = Color(0xFFB3413A);
  static const dangerSoft = Color(0xFFF9E3E1);

  static const waterGradient = <Color>[
    Color(0xFFB9C4BF), // 0 陌生
    Color(0xFF93B3A7), // 1 入门
    Color(0xFF6A9C8C), // 2 有基础
    Color(0xFF3F8574), // 3 熟悉
    Color(0xFF28685A), // 4 精通
    Color(0xFF154A40), // 5 专家
  ];

  static Color water(int level) => waterGradient[level.clamp(0, 5)];
}

const List<String> kLevelNames = ['陌生', '入门', '有基础', '熟悉', '精通', '专家'];

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.brand,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.brand,
    onPrimary: Colors.white,
    primaryContainer: AppColors.brandSoft,
    onPrimaryContainer: const Color(0xFF12352D),
    secondary: AppColors.brandLight,
    secondaryContainer: AppColors.brandSoft,
    onSecondaryContainer: const Color(0xFF12352D),
    tertiary: AppColors.accent,
    tertiaryContainer: AppColors.accentSoft,
    onTertiaryContainer: const Color(0xFF4A2A10),
    surface: AppColors.paper,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkSoft,
    outline: const Color(0xFFA9A497),
    outlineVariant: AppColors.line,
    error: AppColors.danger,
    errorContainer: AppColors.dangerSoft,
    surfaceContainerLowest: AppColors.card,
    surfaceContainerLow: AppColors.card,
    surfaceContainer: const Color(0xFFF1EDE4),
    surfaceContainerHigh: const Color(0xFFEDE8DE),
    surfaceContainerHighest: const Color(0xFFE8E2D6),
  );

  final base = ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.paper,
    splashFactory: InkSparkle.splashFactory,
    visualDensity: VisualDensity.standard,
  );

  final textTheme = base.textTheme.copyWith(
    headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.2, height: 1.3),
    headlineSmall: base.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
    titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.35),
    titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.4),
    titleSmall: base.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.7),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.6),
    bodySmall: base.textTheme.bodySmall?.copyWith(color: AppColors.inkSoft, height: 1.5),
    labelLarge: base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
  );

  return base.copyWith(
    textTheme: textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.paper,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink, letterSpacing: 0.3),
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: AppColors.line, width: 0.8)),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 0.8, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: const TextStyle(color: AppColors.inkFaint),
      labelStyle: const TextStyle(color: AppColors.inkSoft),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.brand, width: 1.6)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.danger)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46),
        side: const BorderSide(color: AppColors.line),
        foregroundColor: AppColors.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.brand,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.card,
      selectedColor: AppColors.brandSoft,
      side: const BorderSide(color: AppColors.line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      labelStyle: const TextStyle(fontSize: 13, color: AppColors.ink),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.card,
      elevation: 0,
      height: 68,
      indicatorColor: AppColors.brandSoft,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? AppColors.brand : AppColors.inkSoft);
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(color: selected ? AppColors.brand : AppColors.inkSoft);
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF24322D),
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink),
      contentTextStyle: const TextStyle(fontSize: 14.5, height: 1.6, color: AppColors.inkSoft),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      showDragHandle: true,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.brand : null),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.brand),
  );
}