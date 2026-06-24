import 'package:flutter/material.dart';

import 'core/network/app_navigator.dart';
import 'core/services/auth_service.dart';
import 'core/theme/app_theme.dart';
import 'views/auth/login_view.dart';
import 'views/shell/main_shell.dart';

class BodyFlexApp extends StatelessWidget {
  const BodyFlexApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BodyFlex Meter',
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      navigatorKey: AppNavigator.key,
      home: AuthService.instance.isLoggedIn
          ? const MainShell()
          : const LoginView(),
    );
  }
}
