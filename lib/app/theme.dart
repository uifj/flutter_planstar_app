import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'network/network_providers.dart';
import 'settings_providers.dart';

/// 应用壳的主题入口。
///
/// 直接复用 `core_design_system` 的三层令牌装配（L0 色板 → L1 语义槽 →
/// L2 ThemeData）。视觉风格：品牌蓝 #1C66E5、
/// 中性灰阶、药丸主按钮、8/12/16/20 圆角。
export 'package:core_design_system/core_design_system.dart'
    show AppColors, AppRadius, AppSpacing, AppTheme, AppTypography, BasePalette;

/// 全局字体族，对应 `pubspec.yaml` 中 `fonts:` 声明的 `ChillRoundGothic`
///（Regular 400 / Medium 500）。
const String appFontFamily = 'ChillRoundGothic';

/// 主题模式控制器。`system` / `light` / `dark` 三态，默认跟随系统。
final class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(appBootstrapProvider).settings.themeMode;

  /// 显式设置。
  Future<void> set(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    await ref.read(appSettingsStorageProvider).saveThemeMode(mode);
  }

  /// 在亮/暗之间切换（当前为 `system` 时切到与系统相反的一侧）。
  Future<void> toggle(Brightness platformBrightness) => set(switch (state) {
    ThemeMode.light => ThemeMode.dark,
    ThemeMode.dark => ThemeMode.light,
    ThemeMode.system =>
      platformBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark,
  });
}

/// 全局主题模式。
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);
