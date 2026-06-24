import 'package:flutter/material.dart';

import 'app.dart';
import 'core/constants/app_config.dart';
import 'core/services/auth_service.dart';
import 'core/services/offline_queue_service.dart';
import 'core/services/preferences_service.dart';
import 'core/services/sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await PreferencesService.instance.init();
  await OfflineQueueService.instance.init();
  await AuthService.instance.loadSession();

  if (AuthService.instance.isLoggedIn && AppConfig.cloudSyncEnabled) {
    SyncService.instance.syncPendingMeasurements();
  }

  runApp(const BodyFlexApp());
}
