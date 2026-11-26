import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'network/network_providers.dart';
import 'settings.dart';

final appSettingsStorageProvider = Provider<AppSettingsStorage>(
  (ref) => AppSettingsStorage(ref.watch(appStoreProvider).preferences),
);

final class PushEnabledController extends Notifier<bool> {
  @override
  bool build() => ref.watch(appBootstrapProvider).settings.pushEnabled;

  Future<void> set(bool enabled) async {
    if (state == enabled) return;
    state = enabled;
    await ref.read(appSettingsStorageProvider).savePushEnabled(enabled);
  }
}

final pushEnabledProvider = NotifierProvider<PushEnabledController, bool>(
  PushEnabledController.new,
);
