import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'datasources/weather/weather_clients.dart';

/// 凭据存储契约。抽成接口是为了单测能换成内存实现——
/// `FlutterSecureStorage` 依赖平台通道，在 widget test 里没有实现。
abstract interface class CredentialStore {
  Future<WeatherCredentials?> read();
  Future<void> save(WeatherCredentials credentials);
  Future<void> clear();
  Future<bool> get hasCredentials;
}

/// 设备内加密存储。
///
/// Android 走 Keystore 支持的 AES-GCM + RSA-OAEP，iOS 走 Keychain。
/// 它防的是"手机丢了 / 别的 App 偷看"，**不防"用户自己 root 后提取"**——
/// 客户端不存在长期安全保存秘密的方案，所以默认策略是让用户自带 Key，
/// 而不是内置一把共享的。
class SecureKeyStore implements CredentialStore {
  SecureKeyStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              // Android 11.x 默认即为 AES-GCM + RSA-OAEP 密钥包裹（API 23+），
              // 无需再指定 encryptedSharedPreferences（该参数已移除）。
              aOptions: AndroidOptions(),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.unlocked,
              ),
            );

  static const _kHost = 'qweather_host';
  static const _kKey = 'qweather_api_key';

  final FlutterSecureStorage _storage;

  @override
  Future<WeatherCredentials?> read() async {
    final host = await _storage.read(key: _kHost);
    final key = await _storage.read(key: _kKey);
    if (host == null || key == null) return null;
    final creds = WeatherCredentials(host: host, apiKey: key);
    return creds.isComplete ? creds : null;
  }

  @override
  Future<void> save(WeatherCredentials credentials) async {
    await _storage.write(key: _kHost, value: credentials.host.trim());
    await _storage.write(key: _kKey, value: credentials.apiKey.trim());
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _kHost);
    await _storage.delete(key: _kKey);
  }

  @override
  Future<bool> get hasCredentials async => (await read()) != null;

  /// 只用于日志/诊断：绝不返回 Key 本身
  Future<String?> describe() async {
    final host = await _storage.read(key: _kHost);
    final key = await _storage.read(key: _kKey);
    if (host == null || key == null) return null;
    final masked = key.length <= 4
        ? '***'
        : '${key.substring(0, 2)}***${key.substring(key.length - 2)}';
    return 'host=$host key=$masked';
  }
}
