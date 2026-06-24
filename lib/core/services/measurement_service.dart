import 'dart:async';

import '../../models/measurement_model.dart';
import '../../models/pending_measurement.dart';
import '../constants/app_config.dart';
import '../network/network_error.dart';
import '../network/network_retry.dart';
import '../network/network_ui_helper.dart';
import 'auth_service.dart';
import 'image_storage_service.dart';
import 'offline_queue_service.dart';
import 'tencent_db_service.dart';

class MeasurementService {
  MeasurementService._();
  static final MeasurementService instance = MeasurementService._();

  bool get _localOnly => !AppConfig.cloudSyncEnabled;

  Stream<List<MeasurementModel>> streamForCurrentTherapist() {
    final therapistName = AuthService.instance.therapistName;
    if (therapistName == null) {
      return Stream.value([]);
    }

    if (_localOnly) {
      return _localStream(therapistName);
    }

    final controller = StreamController<List<MeasurementModel>>();
    Timer? timer;
    StreamSubscription<void>? pendingSub;

    Future<void> emit() async {
      try {
        final list = await fetchAllForCurrentTherapist();
        if (!controller.isClosed) controller.add(list);
      } catch (_) {
        final pending =
            OfflineQueueService.instance.pendingModelsFor(therapistName);
        if (!controller.isClosed) controller.add(pending);
      }
    }

    timer = Timer.periodic(const Duration(seconds: 5), (_) => emit());
    pendingSub = OfflineQueueService.instance.changes.listen((_) => emit());
    emit();

    controller.onCancel = () async {
      timer?.cancel();
      await pendingSub?.cancel();
    };

    return controller.stream;
  }

  Stream<List<MeasurementModel>> _localStream(String therapistName) {
    final controller = StreamController<List<MeasurementModel>>();
    StreamSubscription<void>? pendingSub;

    void emit() {
      final list =
          OfflineQueueService.instance.pendingModelsFor(therapistName);
      if (!controller.isClosed) controller.add(list);
    }

    pendingSub = OfflineQueueService.instance.changes.listen((_) => emit());
    emit();

    controller.onCancel = () async {
      await pendingSub?.cancel();
    };

    return controller.stream;
  }

  Future<List<MeasurementModel>> fetchAllForCurrentTherapist() async {
    final therapistName = AuthService.instance.therapistName;
    if (therapistName == null) return [];

    if (_localOnly) {
      return OfflineQueueService.instance.pendingModelsFor(therapistName);
    }

    try {
      final remote = await NetworkRetry.withExponentialBackoff(
        () => _fetchFromApi(therapistName),
        showUi: false,
      );
      final pending =
          OfflineQueueService.instance.pendingModelsFor(therapistName);
      return _mergeAndSort(pending, remote);
    } catch (e) {
      if (NetworkError.isRecoverable(e)) {
        return OfflineQueueService.instance.pendingModelsFor(therapistName);
      }
      rethrow;
    }
  }

  Future<List<MeasurementModel>> _fetchFromApi(String therapistName) async {
    final rows =
        await TencentDbService.instance.listMeasurements(therapistName);
    return rows.map((row) => MeasurementModel.fromJson(row)).toList();
  }

  List<MeasurementModel> _mergeAndSort(
    List<MeasurementModel> pending,
    List<MeasurementModel> remote,
  ) {
    return [...pending, ...remote]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<MeasurementModel?> fetchLatestForCurrentTherapist() async {
    final list = await fetchAllForCurrentTherapist();
    return list.isEmpty ? null : list.first;
  }

  Future<MeasurementModel> save({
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
    final therapistName = AuthService.instance.therapistName!;

    if (_localOnly) {
      return OfflineQueueService.instance.enqueue(
        therapistId: therapistName,
        tempImagePath: tempImagePath,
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
      );
    }

    try {
      return await NetworkRetry.withExponentialBackoff(
        () => _saveViaApi(
          therapistName: therapistName,
          tempImagePath: tempImagePath,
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
        ),
      );
    } catch (e) {
      if (!NetworkError.isRecoverable(e)) rethrow;

      final model = await OfflineQueueService.instance.enqueue(
        therapistId: therapistName,
        tempImagePath: tempImagePath,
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
      );
      NetworkUiHelper.showOfflineQueued();
      return model;
    }
  }

  Future<MeasurementModel> insertFromPending(PendingMeasurement item) async {
    return _saveViaApi(
      therapistName: item.therapistId,
      tempImagePath: item.localImagePath,
      customerName: item.customerName,
      jointTag: item.jointTag,
      angleValue: item.angleValue,
      pointStartX: item.pointStartX,
      pointStartY: item.pointStartY,
      pointCenterX: item.pointCenterX,
      pointCenterY: item.pointCenterY,
      pointEndX: item.pointEndX,
      pointEndY: item.pointEndY,
      remark: item.remark,
      createdAt: item.createdAt,
      reuseImagePath: true,
    );
  }

  Future<MeasurementModel> _saveViaApi({
    required String therapistName,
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
    DateTime? createdAt,
    bool reuseImagePath = false,
  }) async {
    final imagePath = reuseImagePath
        ? tempImagePath
        : await ImageStorageService.instance.persistMeasurementImage(
            tempImagePath,
          );

    final result = await TencentDbService.instance.insertMeasurement({
      'therapist_name': therapistName,
      'customer_name': customerName.trim(),
      'joint_tag': jointTag.trim(),
      'angle_value': angleValue,
      'image_url': imagePath,
      'point_start_x': pointStartX,
      'point_start_y': pointStartY,
      'point_center_x': pointCenterX,
      'point_center_y': pointCenterY,
      'point_end_x': pointEndX,
      'point_end_y': pointEndY,
      'remark': remark.trim(),
      if (createdAt != null) 'created_at': createdAt.toUtc().toIso8601String(),
    });

    final data = result['data'];
    if (data is! Map) {
      throw StateError('云函数未返回测量记录');
    }
    return MeasurementModel.fromJson(Map<String, dynamic>.from(data));
  }

  Future<MeasurementModel> update({
    required MeasurementModel existing,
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
    if (_localOnly) {
      return OfflineQueueService.instance.update(
        localId: existing.id,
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
        newLocalImagePath: newLocalImagePath,
      );
    }

    if (existing.isPendingSync) {
      throw StateError('离线暂存记录请在网络恢复后自动同步，暂不支持编辑');
    }

    return NetworkRetry.withExponentialBackoff(
      () async {
        var imagePath = existing.imageUrl;
        if (newLocalImagePath != null) {
          imagePath = await ImageStorageService.instance
              .persistMeasurementImage(newLocalImagePath);
        }

        final result = await TencentDbService.instance.updateMeasurement({
          'id': existing.id,
          'customer_name': customerName.trim(),
          'joint_tag': jointTag.trim(),
          'angle_value': angleValue,
          'image_url': imagePath,
          'point_start_x': pointStartX,
          'point_start_y': pointStartY,
          'point_center_x': pointCenterX,
          'point_center_y': pointCenterY,
          'point_end_x': pointEndX,
          'point_end_y': pointEndY,
          'remark': remark.trim(),
        });

        final data = result['data'];
        if (data is! Map) {
          throw StateError('云函数未返回更新后的记录');
        }
        return MeasurementModel.fromJson(Map<String, dynamic>.from(data));
      },
    );
  }

  Future<void> deleteMany(List<MeasurementModel> items) async {
    if (_localOnly) {
      for (final item in items) {
        await OfflineQueueService.instance.removeById(item.id);
        await ImageStorageService.instance.deleteIfExists(item.imageUrl);
      }
      return;
    }

    final remoteIds = <String>[];

    for (final item in items) {
      if (OfflineQueueService.instance.isPendingId(item.id)) {
        await OfflineQueueService.instance.removeById(item.id);
      } else {
        remoteIds.add(item.id);
      }
    }

    if (remoteIds.isEmpty) return;

    await NetworkRetry.withExponentialBackoff(
      () async {
        await TencentDbService.instance.deleteMeasurements(remoteIds);
        for (final item in items) {
          if (!OfflineQueueService.instance.isPendingId(item.id)) {
            await ImageStorageService.instance.deleteIfExists(item.imageUrl);
          }
        }
      },
      showUi: false,
    );
  }

  Future<List<String>> fetchDistinctCustomerNames() async {
    final therapistName = AuthService.instance.therapistName;
    if (therapistName == null) return [];

    if (_localOnly) {
      return OfflineQueueService.instance
          .pendingModelsFor(therapistName)
          .map((m) => m.customerName)
          .toSet()
          .toList()
        ..sort();
    }

    try {
      final names = await NetworkRetry.withExponentialBackoff(
        () => TencentDbService.instance.listCustomerNames(therapistName),
        showUi: false,
      );

      final pendingNames = OfflineQueueService.instance
          .pendingModelsFor(therapistName)
          .map((m) => m.customerName);
      return {...names, ...pendingNames}.toList()..sort();
    } catch (e) {
      if (NetworkError.isRecoverable(e)) {
        return OfflineQueueService.instance
            .pendingModelsFor(therapistName)
            .map((m) => m.customerName)
            .toSet()
            .toList()
          ..sort();
      }
      rethrow;
    }
  }
}
