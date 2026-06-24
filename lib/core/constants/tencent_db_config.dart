/// Sealos 后端 HTTP API 配置（纯 Dio POST，无需 SDK / API Key）。
class TencentDbConfig {
  TencentDbConfig._();

  static const String baseUrl = 'https://yghmnuvuakub.sealosbja.site';
  static const String path = '/insert';

  /// 完整请求 URL
  static String get insertMeasurementUrl => '$baseUrl$path';

  static const String measurementsTable = 'measurements';
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);
}
