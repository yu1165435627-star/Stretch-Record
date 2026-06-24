import 'measurement_model.dart';

class PendingMeasurement {
  PendingMeasurement({
    required this.localId,
    required this.therapistId,
    required this.localImagePath,
    required this.customerName,
    required this.jointTag,
    required this.angleValue,
    required this.pointStartX,
    required this.pointStartY,
    required this.pointCenterX,
    required this.pointCenterY,
    required this.pointEndX,
    required this.pointEndY,
    required this.remark,
    required this.createdAt,
  });

  final String localId;
  final String therapistId;
  final String localImagePath;
  final String customerName;
  final String jointTag;
  final double angleValue;
  final double pointStartX;
  final double pointStartY;
  final double pointCenterX;
  final double pointCenterY;
  final double pointEndX;
  final double pointEndY;
  final String remark;
  final DateTime createdAt;

  factory PendingMeasurement.fromMap(Map<String, dynamic> map) {
    return PendingMeasurement(
      localId: map['local_id'] as String,
      therapistId: map['therapist_id'] as String,
      localImagePath: map['local_image_path'] as String,
      customerName: map['customer_name'] as String,
      jointTag: map['joint_tag'] as String,
      angleValue: (map['angle_value'] as num).toDouble(),
      pointStartX: (map['point_start_x'] as num).toDouble(),
      pointStartY: (map['point_start_y'] as num).toDouble(),
      pointCenterX: (map['point_center_x'] as num).toDouble(),
      pointCenterY: (map['point_center_y'] as num).toDouble(),
      pointEndX: (map['point_end_x'] as num).toDouble(),
      pointEndY: (map['point_end_y'] as num).toDouble(),
      remark: map['remark'] as String? ?? '',
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() => {
        'local_id': localId,
        'therapist_id': therapistId,
        'local_image_path': localImagePath,
        'customer_name': customerName,
        'joint_tag': jointTag,
        'angle_value': angleValue,
        'point_start_x': pointStartX,
        'point_start_y': pointStartY,
        'point_center_x': pointCenterX,
        'point_center_y': pointCenterY,
        'point_end_x': pointEndX,
        'point_end_y': pointEndY,
        'remark': remark,
        'created_at': createdAt.toIso8601String(),
      };

  MeasurementModel toMeasurementModel({bool isPendingSync = true}) {
    return MeasurementModel(
      id: localId,
      therapistId: therapistId,
      customerName: customerName,
      jointTag: jointTag,
      angleValue: angleValue,
      imageUrl: localImagePath,
      pointStartX: pointStartX,
      pointStartY: pointStartY,
      pointCenterX: pointCenterX,
      pointCenterY: pointCenterY,
      pointEndX: pointEndX,
      pointEndY: pointEndY,
      remark: remark,
      createdAt: createdAt,
      isPendingSync: isPendingSync,
    );
  }
}
