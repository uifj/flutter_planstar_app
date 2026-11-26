import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'network/network_providers.dart';
import 'settings_providers.dart';

/// 应用语言控制器。`null` 表示跟随系统，显式设置后覆盖系统语言。
final class AppLocaleController extends Notifier<Locale?> {
  @override
  Locale? build() => ref.watch(appBootstrapProvider).settings.locale;

  /// 显式设置语言；传 `null` 恢复跟随系统。
  Future<void> set(Locale? locale) async {
    if (state == locale) return;
    state = locale;
    await ref.read(appSettingsStorageProvider).saveLocale(locale);
  }
}

/// 全局语言覆盖（`null` = 跟随系统）。
final appLocaleProvider = NotifierProvider<AppLocaleController, Locale?>(
  AppLocaleController.new,
);
