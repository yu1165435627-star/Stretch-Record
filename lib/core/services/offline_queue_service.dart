import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../models/measurement_model.dart';
import '../../models/pending_measurement.dart';
import '../constants/app_config.dart';
import 'preferences_service.dart';

/// 本地测量存储；云端开启时兼作离线同步队列。
class OfflineQueueService {
  OfflineQueueService._();
  static final OfflineQueueService instance = OfflineQueueService._();

  static const _queueKey = 'offline_measurements_queue';

  final _changesController = StreamController<void>.broadcast();
  List<PendingMeasurement> _queue = [];

  Stream<void> get changes => _changesController.stream;
  bool get hasPending => _queue.isNotEmpty;
  bool get isOfflineMode =>
      AppConfig.cloudSyncEnabled && _queue.isNotEmpty;

  Future<void> init() async {
    await _loadQueue();
  }

  List<MeasurementModel> pendingModelsFor(String? therapistId) {
    if (therapistId == null) return [];
    return _queue
        .where((item) => item.therapistId == therapistId)
        .map(
          (item) => item.toMeasurementModel(
            isPendingSync: AppConfig.cloudSyncEnabled,
          ),
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  bool isPendingId(String id) => _queue.any((item) => item.localId == id);

  Future<MeasurementModel> enqueue({
    required String therapistId,
    required String tempImagePath,
    required String customerName,
    required String jointTag,
    required double angleValue,
    required double pointStartX,
    required double pointStartY,
    required double pointCenterX,
    required double pointCenterY,
    required double pointEndX,
    required double pointEndY,
    required String remark,
  }) async {
    final localId = const Uuid().v4();
    final persistedPath = await _persistImage(tempImagePath, localId);

    final pending = PendingMeasurement(
      localId: localId,
      therapistId: therapistId,
      localImagePath: persistedPath,
      customerName: customerName,
      jointTag: jointTag,
      angleValue: angleValue,
      pointStartX: pointStartX,
      pointStartY: pointStartY,
      pointCenterX: pointCenterX,
      pointCenterY: pointCenterY,
      pointEndX: pointEndX,
      pointEndY: pointEndY,
      remark: remark,
      createdAt: DateTime.now().toUtc(),
    );

    _queue.add(pending);
    await _saveQueue();
    _changesController.add(null);
    return pending.toMeasurementModel(
      isPendingSync: AppConfig.cloudSyncEnabled,
    );
  }

  Future<MeasurementModel> update({
    required String localId,
    required String customerName,
    required String jointTag,
    required double angleValue,
    required double pointStartX,
    required double pointStartY,
    required double pointCenterX,
    required double pointCenterY,
    required double pointEndX,
    required double pointEndY,
    required String remark,
    String? newLocalImagePath,
  }) async {
    final index = _queue.indexWhere((e) => e.localId == localId);
    if (index == -1) {
      throw StateError('记录不存在');
    }

    final existing = _queue[index];
    var imagePath = existing.localImagePath;
    if (newLocalImagePath != null) {
      await _deleteImageIfExists(existing.localImagePath);
      imagePath = await _persistImage(newLocalImagePath, localId);
    }

    final updated = PendingMeasurement(
      localId: existing.localId,
      therapistId: existing.therapistId,
      localImagePath: imagePath,
      customerName: customerName,
      jointTag: jointTag,
      angleValue: angleValue,
      pointStartX: pointStartX,
      pointStartY: pointStartY,
      pointCenterX: pointCenterX,
      pointCenterY: pointCenterY,
      pointEndX: pointEndX,
      pointEndY: pointEndY,
      remark: remark,
      createdAt: existing.createdAt,
    );

    _queue[index] = updated;
    await _saveQueue();
    _changesController.add(null);
    return updated.toMeasurementModel(
      isPendingSync: AppConfig.cloudSyncEnabled,
    );
  }

  Future<void> removeById(String localId) async {
    final item = _queue.where((e) => e.localId == localId).firstOrNull;
    if (item == null) return;

    _queue.removeWhere((e) => e.localId == localId);
    await _saveQueue();
    await _deleteImageIfExists(item.localImagePath);
    _changesController.add(null);
  }

  Future<String> _persistImage(String sourcePath, String localId) async {
    final dir = await _pendingImagesDir();
    final ext = path.extension(sourcePath).isEmpty ? '.jpg' : path.extension(sourcePath);
    final destPath = path.join(dir.path, '$localId$ext');
    await File(sourcePath).copy(destPath);
    return destPath;
  }

  Future<Directory> _pendingImagesDir() async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(path.join(appDir.path, 'pending_images'));
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> _loadQueue() async {
    final raw = PreferencesService.instance.prefs.getString(_queueKey);
    if (raw == null) {
      _queue = [];
      return;
    }
    final list = jsonDecode(raw) as List<dynamic>;
    _queue = list
        .map((item) => PendingMeasurement.fromMap(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList();
  }

  Future<void> _saveQueue() async {
    final encoded = jsonEncode(_queue.map((e) => e.toMap()).toList());
    await PreferencesService.instance.prefs.setString(_queueKey, encoded);
  }

  Future<void> _deleteImageIfExists(String imagePath) async {
    try {
      final file = File(imagePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  List<PendingMeasurement> snapshot() => List.unmodifiable(_queue);
}

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull {
    final iterator = this.iterator;
    if (!iterator.moveNext()) return null;
    return iterator.current;
  }
}
