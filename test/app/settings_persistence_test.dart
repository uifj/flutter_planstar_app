import 'package:core/storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planstar/app/locale.dart';
import 'package:planstar/app/network/app_bootstrap.dart';
import 'package:planstar/app/network/network_providers.dart';
import 'package:planstar/app/settings.dart';
import 'package:planstar/app/settings_providers.dart';
import 'package:planstar/app/theme.dart';

AppStore _createStore([Map<String, String>? preferences]) => AppStore(
  preferences: MemoryKeyValueStore(preferences),
  secure: MemorySecureStore(),
);

ProviderContainer _createContainer(AppBootstrap bootstrap) {
  final ProviderContainer container = ProviderContainer(
    overrides: <Override>[appBootstrapProvider.overrideWithValue(bootstrap)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('缺失或损坏的偏好回退到安全默认值', () {
    const AppSettings defaults = AppSettings();
    expect(defaults.themeMode, ThemeMode.system);
    expect(defaults.locale, isNull);
    expect(defaults.pushEnabled, isTrue);

    final AppSettings restored = AppSettings.fromRaw(
      themeMode: '99',
      locale: 'fr',
      pushEnabled: 'invalid',
    );
    expect(restored.themeMode, ThemeMode.system);
    expect(restored.locale, isNull);
    expect(restored.pushEnabled, isTrue);
  });

  test('启动装配在首帧前恢复主题、语言和通知开关', () async {
    final AppBootstrap bootstrap = await loadAppBootstrap(
      store: _createStore(<String, String>{
        themeModeStorageKey: '${ThemeMode.dark.index}',
        appLocaleStorageKey: 'en',
        pushEnabledStorageKey: 'false',
      }),
    );

    expect(bootstrap.settings.themeMode, ThemeMode.dark);
    expect(bootstrap.settings.locale, const Locale('en'));
    expect(bootstrap.settings.pushEnabled, isFalse);

    final ProviderContainer container = _createContainer(bootstrap);
    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(container.read(appLocaleProvider), const Locale('en'));
    expect(container.read(pushEnabledProvider), isFalse);
  });

  test('切换设置后重建应用容器仍保留用户配置', () async {
    final AppStore store = _createStore();
    final AppBootstrap firstBootstrap = await loadAppBootstrap(store: store);
    final ProviderContainer first = _createContainer(firstBootstrap);

    await first.read(themeModeProvider.notifier).set(ThemeMode.dark);
    await first.read(appLocaleProvider.notifier).set(const Locale('en'));
    await first.read(pushEnabledProvider.notifier).set(false);

    expect(await store.preferences.read(themeModeStorageKey), '2');
    expect(await store.preferences.read(appLocaleStorageKey), 'en');
    expect(await store.preferences.read(pushEnabledStorageKey), 'false');

    final AppBootstrap secondBootstrap = await loadAppBootstrap(store: store);
    final ProviderContainer second = _createContainer(secondBootstrap);
    expect(second.read(themeModeProvider), ThemeMode.dark);
    expect(second.read(appLocaleProvider), const Locale('en'));
    expect(second.read(pushEnabledProvider), isFalse);
  });

  test('恢复跟随系统语言会清除显式语言偏好', () async {
    final AppStore store = _createStore(<String, String>{
      appLocaleStorageKey: 'zh',
    });
    final AppBootstrap firstBootstrap = await loadAppBootstrap(store: store);
    final ProviderContainer first = _createContainer(firstBootstrap);

    await first.read(appLocaleProvider.notifier).set(null);

    expect(await store.preferences.read(appLocaleStorageKey), isNull);
    final AppBootstrap secondBootstrap = await loadAppBootstrap(store: store);
    final ProviderContainer second = _createContainer(secondBootstrap);
    expect(second.read(appLocaleProvider), isNull);
  });

  test('退出登录不会清除设备级设置', () async {
    final AppStore store = _createStore(<String, String>{
      themeModeStorageKey: '${ThemeMode.dark.index}',
      appLocaleStorageKey: 'en',
      pushEnabledStorageKey: 'false',
    });

    await store.onLogout();

    final AppBootstrap bootstrap = await loadAppBootstrap(store: store);
    expect(bootstrap.settings.themeMode, ThemeMode.dark);
    expect(bootstrap.settings.locale, const Locale('en'));
    expect(bootstrap.settings.pushEnabled, isFalse);
  });
}
