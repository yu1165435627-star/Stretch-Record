import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:http/http.dart';

/// 判断是否为可恢复的网络层错误（握手失败、连接中断等）。
class NetworkError {
  NetworkError._();

  static bool isRecoverable(Object error) {
    if (error is HandshakeException ||
        error is SocketException ||
        error is TimeoutException) {
      return true;
    }
    if (error is DioException) {
      return _textLooksLikeNetworkIssue(error.message ?? error.toString());
    }
    final typeName = error.runtimeType.toString();
    if (typeName.contains('PgException') ||
        typeName.contains('PostgreSQLException')) {
      return true;
    }
    if (error is ClientException) {
      return _textLooksLikeNetworkIssue(error.message);
    }
    return _textLooksLikeNetworkIssue(error.toString());
  }

  static bool _textLooksLikeNetworkIssue(String text) {
    return text.contains('HandshakeException') ||
        text.contains('SocketException') ||
        text.contains('Connection reset') ||
        text.contains('Connection timed out') ||
        text.contains('Network is unreachable');
  }

  static String friendlyMessage(Object error) {
    if (isRecoverable(error)) {
      return '网络连接不稳定，请稍后重试';
    }
    return error.toString();
  }
}
