import 'dart:io';

import 'package:core/result.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/network/network_providers.dart';
import 'release_info.dart';
import 'update_api.dart';

/// 应用更新编排：检查 → 比较版本 → 下载 → 校验 SHA-256 → 触发安装。
final class AppUpdater {
  const AppUpdater({required this.api, required this.dio});

  final UpdateApi api;
  final Dio dio;

  /// 当前版本号（pubspec `version: x.y.z+<code>` 的 code 段）。
  Future<int> currentVersionCode() async {
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      return int.tryParse(info.buildNumber) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// 检查更新：有更新返回 [ReleaseInfo]，已最新返回 null。
  /// 网络失败不吞异常，交由调用方决定提示文案。
  Future<ReleaseInfo?> checkForUpdate() async {
    final int code = await currentVersionCode();
    final result = await api.check(versionCode: code);
    return result.fold<ReleaseInfo?>(
      onSuccess: (ReleaseInfo info) => info.latest ? null : info,
      onFailure: (Failure failure) => throw failure,
    );
  }

  /// 下载 APK 到临时目录并校验 SHA-256，返回本地文件。
  ///
  /// 校验失败会删除半成品文件并抛 [StateError]，避免装进一个损坏的包。
  Future<File> downloadApk(ReleaseInfo release) async {
    final Directory dir = await getTemporaryDirectory();
    final File file = File(
      '${dir.path}/planstar-${release.versionName}-${release.versionCode}.apk',
    );
    await dio.download(release.downloadUrl, file.path);
    // 流式哈希，避免把整个 APK 读进内存。
    final Digest digest = await sha256.bind(file.openRead()).first;
    if (digest.toString() != release.sha256) {
      await file.delete();
      throw StateError('APK SHA-256 校验失败');
    }
    return file;
  }

  /// 触发系统安装（open_filex 打开 APK 调起安装器）。
  Future<void> install(File apk) async {
    await OpenFilex.open(apk.path);
  }
}

/// 更新接口（依赖全局 [apiClientProvider]，不自建 HTTP 客户端）。
final updateApiProvider = Provider<UpdateApi>(
  (ref) => UpdateApi(client: ref.watch(apiClientProvider)),
);

/// 更新编排器（下载走全局 [dioProvider]）。
final appUpdaterProvider = Provider<AppUpdater>(
  (ref) => AppUpdater(
    api: ref.watch(updateApiProvider),
    dio: ref.watch(dioProvider),
  ),
);
