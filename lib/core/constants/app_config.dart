/// 应用级开关。关闭后测量数据仅保存在本机，不上传云端。
class AppConfig {
  AppConfig._();

  static const bool cloudSyncEnabled = false;
}
