import 'package:flutter/material.dart';

import 'app_navigator.dart';

/// 网络重试过程中的全局 UI 提示。
class NetworkUiHelper {
  NetworkUiHelper._();

  static bool _retryDialogVisible = false;

  static void showRetryDialog() {
    if (_retryDialogVisible) return;
    final context = AppNavigator.key.currentContext;
    if (context == null) return;

    _retryDialogVisible = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text('网络连接中'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text('当前网络环境不佳，正在尝试重连...'),
            ],
          ),
        ),
      ),
    );
  }

  static void dismiss() {
    if (!_retryDialogVisible) return;
    final context = AppNavigator.key.currentContext;
    if (context != null && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    _retryDialogVisible = false;
  }

  static void showOfflineQueued() {
    final context = AppNavigator.key.currentContext;
    if (context == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('已暂存至本地，网络恢复后将自动同步至云端'),
        duration: Duration(seconds: 4),
      ),
    );
  }

  static void showSyncSuccess(int count) {
    if (count <= 0) return;
    final context = AppNavigator.key.currentContext;
    if (context == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已静默同步 $count 条离线测量记录'),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
