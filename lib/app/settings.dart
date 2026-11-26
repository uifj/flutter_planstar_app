import 'package:core/storage.dart';
import 'package:flutter/material.dart';

const String themeModeStorageKey = 'themeMode';
const String appLocaleStorageKey = 'appLocale';
const String pushEnabledStorageKey = 'pushEnabled';

final class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.locale,
    this.pushEnabled = true,
  });

  factory AppSettings.fromRaw({
    String? themeMode,
    String? locale,
    String? pushEnabled,
  }) {
    final int? themeIndex = int.tryParse(themeMode ?? '');
    final ThemeMode restoredTheme =
        themeIndex != null &&
            themeIndex >= 0 &&
            themeIndex < ThemeMode.values.length
        ? ThemeMode.values[themeIndex]
        : ThemeMode.system;
    final Locale? restoredLocale = switch (locale) {
      'zh' || 'en' => Locale(locale!),
      _ => null,
    };
    final bool restoredPushEnabled = switch (pushEnabled) {
      'false' => false,
      _ => true,
    };
    return AppSettings(
      themeMode: restoredTheme,
      locale: restoredLocale,
      pushEnabled: restoredPushEnabled,
    );
  }

  final ThemeMode themeMode;
  final Locale? locale;
  final bool pushEnabled;
}

final class AppSettingsStorage {
  AppSettingsStorage(this._preferences);

  final KeyValueStore _preferences;
  Future<void> _pendingWrites = Future<void>.value();

  Future<AppSettings> load() async {
    final List<String?> values = await Future.wait<String?>(<Future<String?>>[
      _read(themeModeStorageKey),
      _read(appLocaleStorageKey),
      _read(pushEnabledStorageKey),
    ]);
    return AppSettings.fromRaw(
      themeMode: values[0],
      locale: values[1],
      pushEnabled: values[2],
    );
  }

  Future<void> saveThemeMode(ThemeMode mode) => _enqueue(() async {
    try {
      await _preferences.writeInt(themeModeStorageKey, mode.index);
    } catch (error) {
      debugPrint('[settings] 写入主题模式失败：$error');
    }
  });

  Future<void> saveLocale(Locale? locale) => _enqueue(() async {
    try {
      if (locale == null) {
        await _preferences.delete(appLocaleStorageKey);
      } else {
        await _preferences.writeString(
          appLocaleStorageKey,
          locale.languageCode,
        );
      }
    } catch (error) {
      debugPrint('[settings] 写入界面语言失败：$error');
    }
  });

  Future<void> savePushEnabled(bool enabled) => _enqueue(() async {
    try {
      await _preferences.writeBool(pushEnabledStorageKey, enabled);
    } catch (error) {
      debugPrint('[settings] 写入通知开关失败：$error');
    }
  });

  Future<String?> _read(String key) async {
    try {
      return await _preferences.read(key);
    } catch (error) {
      debugPrint('[settings] 读取 $key 失败：$error');
      return null;
    }
  }

  Future<void> _enqueue(Future<void> Function() operation) {
    final Future<void> next = _pendingWrites.then((_) => operation());
    _pendingWrites = next;
    return next;
  }
}
