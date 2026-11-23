/// 应用更新检查结果（`GET /v1/update/check` 响应模型）。
///
/// 后端在「无更新或已最新」时只回 `{"latest":true}`；有更新时回
/// `{"latest":false, versionCode, versionName, downloadUrl, sha256,
///   sizeBytes, force, changelog}`。
final class ReleaseInfo {
  const ReleaseInfo({
    required this.latest,
    this.versionCode = 0,
    this.versionName = '',
    this.downloadUrl = '',
    this.sha256 = '',
    this.sizeBytes = 0,
    this.force = false,
    this.changelog = '',
  });

  /// 是否已是最新（true 表示无需更新）。
  final bool latest;

  /// 最新版本号（整型递增，客户端据此比较）。
  final int versionCode;

  /// 最新版本名（展示用，如 `1.0.2`）。
  final String versionName;

  /// 安装包直链（OSS/CDN）。
  final String downloadUrl;

  /// 安装包 SHA-256（小写十六进制）。
  final String sha256;

  /// 安装包大小（字节）。
  final int sizeBytes;

  /// 是否强制升级。
  final bool force;

  /// 更新日志（纯文本）。
  final String changelog;

  factory ReleaseInfo.fromJson(Map<String, dynamic> json) => ReleaseInfo(
    latest: json['latest'] as bool? ?? true,
    versionCode: _asInt(json['versionCode']),
    versionName: json['versionName'] as String? ?? '',
    downloadUrl: json['downloadUrl'] as String? ?? '',
    sha256: json['sha256'] as String? ?? '',
    sizeBytes: _asInt(json['sizeBytes']),
    force: json['force'] as bool? ?? false,
    changelog: json['changelog'] as String? ?? '',
  );

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }
}
