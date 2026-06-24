import '../../models/pending_measurement.dart';
import '../constants/app_config.dart';
import '../network/network_retry.dart';
import '../network/network_ui_helper.dart';
import 'auth_service.dart';
import 'measurement_service.dart';
import 'offline_queue_service.dart';

/// 将离线队列静默同步至腾讯云 PostgreSQL。
class SyncService {
  SyncService._();
  static final SyncService instance = SyncService._();

  bool _isSyncing = false;

  Future<int> syncPendingMeasurements({bool showUi = false}) async {
    if (!AppConfig.cloudSyncEnabled) return 0;
    if (_isSyncing) return 0;
    if (!AuthService.instance.isLoggedIn) return 0;

    final queue = OfflineQueueService.instance.snapshot();
    if (queue.isEmpty) return 0;

    _isSyncing = true;
    var syncedCount = 0;

    try {
      for (final item in List<PendingMeasurement>.from(queue)) {
        try {
          await NetworkRetry.withExponentialBackoff(
            () => MeasurementService.instance.insertFromPending(item),
            showUi: showUi,
          );
          await OfflineQueueService.instance.removeById(item.localId);
          syncedCount++;
        } catch (_) {
          break;
        }
      }

      if (syncedCount > 0) {
        NetworkUiHelper.showSyncSuccess(syncedCount);
      }
    } finally {
      _isSyncing = false;
    }

    return syncedCount;
  }
}
