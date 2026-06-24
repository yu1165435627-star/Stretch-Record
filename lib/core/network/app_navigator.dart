import 'package:flutter/material.dart';

/// 全局 Navigator，供无 BuildContext 的网络层弹出提示。
class AppNavigator {
  AppNavigator._();

  static final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
}
