import 'package:core/storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planstar/app/app.dart' show appLocalizationsDelegates;
import 'package:planstar/app/locale.dart';
import 'package:planstar/app/network/app_bootstrap.dart';
import 'package:planstar/app/network/network_providers.dart';
import 'package:planstar/app/settings.dart';
import 'package:planstar/app/settings_providers.dart';
import 'package:planstar/app/theme.dart';
import 'package:planstar/features/user/settings_page.dart';
import 'package:planstar/l10n/generated/app_localizations.dart';

Widget _buildApp(ProviderContainer container) => UncontrolledProviderScope(
  container: container,
  child: Consumer(
    builder: (BuildContext context, WidgetRef ref, Widget? child) =>
        MaterialApp(
          locale: ref.watch(appLocaleProvider) ?? const Locale('zh'),
          themeMode: ref.watch(themeModeProvider),
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsPage(),
        ),
  ),
);

void main() {
  testWidgets('设置页切换立即生效，重建应用后保持主题、语言和通知状态', (WidgetTester tester) async {
    final AppStore store = AppStore(
      preferences: MemoryKeyValueStore(),
      secure: MemorySecureStore(),
    );
    final AppBootstrap bootstrap = await loadAppBootstrap(store: store);
    final ProviderContainer first = ProviderContainer(
      overrides: <Override>[
        appBootstrapProvider.overrideWithValue(bootstrap),
        useDemoProvider.overrideWithValue(true),
      ],
    );
    addTearDown(first.dispose);

    await tester.pumpWidget(_buildApp(first));
    await tester.pumpAndSettle();

    expect(find.text('跟随系统'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

    await tester.tap(find.text('深色模式'));
    await tester.pumpAndSettle();
    expect(first.read(themeModeProvider), ThemeMode.light);
    expect(find.text('关闭'), findsOneWidget);

    await tester.tap(find.text('深色模式'));
    await tester.pumpAndSettle();
    expect(first.read(themeModeProvider), ThemeMode.dark);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );

    await tester.tap(find.text('语言'));
    await tester.pumpAndSettle();
    expect(first.read(appLocaleProvider), const Locale('en'));
    expect(find.text('Dark mode'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(first.read(pushEnabledProvider), isFalse);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(tester.takeException(), isNull);

    expect(await store.preferences.read(themeModeStorageKey), '2');
    expect(await store.preferences.read(appLocaleStorageKey), 'en');
    expect(await store.preferences.read(pushEnabledStorageKey), 'false');

    final AppBootstrap restartedBootstrap = await loadAppBootstrap(
      store: store,
    );
    final ProviderContainer restarted = ProviderContainer(
      overrides: <Override>[
        appBootstrapProvider.overrideWithValue(restartedBootstrap),
        useDemoProvider.overrideWithValue(true),
      ],
    );
    addTearDown(restarted.dispose);

    await tester.pumpWidget(_buildApp(restarted));
    await tester.pumpAndSettle();

    expect(restarted.read(themeModeProvider), ThemeMode.dark);
    expect(restarted.read(appLocaleProvider), const Locale('en'));
    expect(restarted.read(pushEnabledProvider), isFalse);
    expect(find.text('Dark mode'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(tester.takeException(), isNull);
  });
}
