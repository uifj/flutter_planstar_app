import 'package:core/network.dart';
import 'package:core/result.dart';

import '../../app/network/api_paths.dart';
import 'release_info.dart';

/// 应用更新接口。
///
/// | 用途 | 方法 | 路径 |
/// |---|---|---|
/// | 检查更新 | GET | `v1/update/check?platform=&channel=&versionCode=` |
///
/// 端点匿名可访问，响应为裸 JSON（非 `{code,message,data}` 信封），统一用
/// [PassthroughEnvelope] 取原始 body。
final class UpdateApi {
  const UpdateApi({required ApiClient client}) : _client = client;

  final ApiClient _client;

  /// 检查是否有更新。[versionCode] 是当前版本号（整型）。
  Future<Result<ReleaseInfo>> check({
    required int versionCode,
    String platform = 'android',
    String channel = 'stable',
  }) {
    return _client.get<ReleaseInfo>(
      ApiPaths.updateCheck,
      queryParameters: <String, dynamic>{
        'platform': platform,
        'channel': channel,
        'versionCode': versionCode,
      },
      envelope: const PassthroughEnvelope(),
      parser: (Object? data) => ReleaseInfo.fromJson(_asMap(data)),
    );
  }
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map<Object?, Object?>) {
    return value.map(
      (Object? key, Object? item) => MapEntry<String, dynamic>('$key', item),
    );
  }
  return const <String, dynamic>{};
}
