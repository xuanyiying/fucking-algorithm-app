import 'package:flutter/material.dart';

/// 「清墨」设计系统
///
/// 冷纸底色（干净通透）+ 青蓝主色（钢笔墨色）+ 火橙点缀（打卡/强调），
/// 数字与代码统一使用等宽字体，呼应"算法小抄"的气质。
abstract final class AppInk {
  // 青蓝主色
  static const ink = Color(0xFF0E7490);
  static const inkDeep = Color(0xFF0A4E63);
  static const inkContainer = Color(0xFFD4EDF5);
  static const onInkContainer = Color(0xFF083344);

  // 火橙强调色
  static const fire = Color(0xFFD4551E);
  static const fireDeep = Color(0xFFB03A0F);
  static const fireContainer = Color(0xFFFFE1CF);
  static const onFireContainer = Color(0xFF54230A);

  // 冷纸色阶（浅色）：去掉暖黄，改为高亮度的冷调中性色
  static const paper = Color(0xFFF7F9FA);
  static const paperLow = Color(0xFFF0F4F6);
  static const paperMid = Color(0xFFE9EEF1);
  static const paperHigh = Color(0xFFE2E8EC);
  static const paperHighest = Color(0xFFDAE2E7);
  static const paperOutline = Color(0xFF6F7B85);
  static const paperOutlineVariant = Color(0xFFD5DDE3);
  static const onPaper = Color(0xFF10181C);
  static const onPaperVariant = Color(0xFF4A5760);

  // 夜墨色阶（深色）：冷调中性深色，避免暖棕带来的闷感
  static const nightInk = Color(0xFF7FD4E8);
  static const nightOnInk = Color(0xFF003844);
  static const nightInkContainer = Color(0xFF134E5C);
  static const nightOnInkContainer = Color(0xFFCDEEF7);
  static const nightFire = Color(0xFFFFB68C);
  static const nightOnFire = Color(0xFF5A2308);
  static const nightFireContainer = Color(0xFF8A3D14);
  static const nightOnFireContainer = Color(0xFFFFDBC7);
  static const nightPaper = Color(0xFF0F1417);
  static const nightLowest = Color(0xFF0A0E11);
  static const nightLow = Color(0xFF151B1F);
  static const nightMid = Color(0xFF1A2126);
  static const nightHigh = Color(0xFF222A30);
  static const nightHighest = Color(0xFF2B343B);
  static const nightOutline = Color(0xFF6F7C85);
  static const nightOutlineVariant = Color(0xFF2E373D);
  static const nightOnPaper = Color(0xFFE4EAED);
  static const nightOnPaperVariant = Color(0xFFA9B6BE);
}

/// 等宽数字/代码风格，用于编号、统计等
const monoFontFeatures = [FontFeature.tabularFigures()];

ThemeData buildAppTheme(Brightness brightness) {
  final cs = brightness == Brightness.light ? _lightScheme() : _darkScheme();
  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    splashFactory: InkRipple.splashFactory,
    fontFamilyFallback: const [
      'PingFang SC',
      'Noto Sans SC',
      'Microsoft YaHei',
    ],
    appBarTheme: AppBarTheme(
      backgroundColor: cs.surface,
      foregroundColor: cs.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: false,
      titleSpacing: 16,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.2,
        color: cs.onSurface,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: cs.primary,
      unselectedLabelColor: cs.outline,
      indicatorColor: cs.primary,
      labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
      dividerColor: Colors.transparent,
      overlayColor: WidgetStatePropertyAll(cs.primary.withValues(alpha: 0.06)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cs.surfaceContainerLow,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      hintStyle: TextStyle(color: cs.outline),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: cs.primary, width: 1.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: cs.inverseSurface,
      contentTextStyle: TextStyle(color: cs.onInverseSurface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: cs.surfaceContainerLowest,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: cs.outlineVariant.withValues(alpha: 0.5),
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: cs.primary,
      linearTrackColor: cs.surfaceContainerHighest,
    ),
    expansionTileTheme: ExpansionTileThemeData(
      iconColor: cs.outline,
      collapsedIconColor: cs.outline,
    ),
  );
}

ColorScheme _lightScheme() {
  final base = ColorScheme.fromSeed(seedColor: AppInk.ink);
  return base.copyWith(
    primary: AppInk.ink,
    primaryContainer: AppInk.inkContainer,
    onPrimaryContainer: AppInk.onInkContainer,
    tertiary: AppInk.fire,
    onTertiary: Colors.white,
    tertiaryContainer: AppInk.fireContainer,
    onTertiaryContainer: AppInk.onFireContainer,
    surface: AppInk.paper,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: AppInk.paperLow,
    surfaceContainer: AppInk.paperMid,
    surfaceContainerHigh: AppInk.paperHigh,
    surfaceContainerHighest: AppInk.paperHighest,
    onSurface: AppInk.onPaper,
    onSurfaceVariant: AppInk.onPaperVariant,
    outline: AppInk.paperOutline,
    outlineVariant: AppInk.paperOutlineVariant,
  );
}

ColorScheme _darkScheme() {
  final base = ColorScheme.fromSeed(
    seedColor: AppInk.nightInk,
    brightness: Brightness.dark,
  );
  return base.copyWith(
    primary: AppInk.nightInk,
    onPrimary: AppInk.nightOnInk,
    primaryContainer: AppInk.nightInkContainer,
    onPrimaryContainer: AppInk.nightOnInkContainer,
    tertiary: AppInk.nightFire,
    onTertiary: AppInk.nightOnFire,
    tertiaryContainer: AppInk.nightFireContainer,
    onTertiaryContainer: AppInk.nightOnFireContainer,
    surface: AppInk.nightPaper,
    surfaceContainerLowest: AppInk.nightLowest,
    surfaceContainerLow: AppInk.nightLow,
    surfaceContainer: AppInk.nightMid,
    surfaceContainerHigh: AppInk.nightHigh,
    surfaceContainerHighest: AppInk.nightHighest,
    onSurface: AppInk.nightOnPaper,
    onSurfaceVariant: AppInk.nightOnPaperVariant,
    outline: AppInk.nightOutline,
    outlineVariant: AppInk.nightOutlineVariant,
  );
}
