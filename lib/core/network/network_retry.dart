import 'network_error.dart';
import 'network_ui_helper.dart';

/// 对网络请求执行最多 3 次指数退避重试。
class NetworkRetry {
  NetworkRetry._();

  static const int maxRetries = 3;
  static const int totalAttempts = maxRetries + 1;

  static Future<T> withExponentialBackoff<T>(
    Future<T> Function() action, {
    bool showUi = true,
  }) async {
    var dialogShown = false;

    try {
      for (var attempt = 0; attempt < totalAttempts; attempt++) {
        try {
          return await action();
        } catch (error) {
          if (!NetworkError.isRecoverable(error) || attempt == totalAttempts - 1) {
            rethrow;
          }
          if (showUi && !dialogShown) {
            dialogShown = true;
            NetworkUiHelper.showRetryDialog();
          }
          final delayMs = 500 * (1 << attempt);
          await Future<void>.delayed(Duration(milliseconds: delayMs));
        }
      }
      throw Exception('网络请求失败');
    } finally {
      if (showUi && dialogShown) {
        NetworkUiHelper.dismiss();
      }
    }
  }
}
