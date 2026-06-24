class MeasurementModel {
  MeasurementModel({
    required this.id,
    required this.therapistId,
    required this.customerName,
    required this.jointTag,
    required this.angleValue,
    required this.imageUrl,
    required this.pointStartX,
    required this.pointStartY,
    required this.pointCenterX,
    required this.pointCenterY,
    required this.pointEndX,
    required this.pointEndY,
    required this.remark,
    required this.createdAt,
    this.isPendingSync = false,
  });

  final String id;
  final String therapistId;
  final String customerName;
  final String jointTag;
  final double angleValue;
  final String imageUrl;
  final double pointStartX;
  final double pointStartY;
  final double pointCenterX;
  final double pointCenterY;
  final double pointEndX;
  final double pointEndY;
  final String remark;
  final DateTime createdAt;
  final bool isPendingSync;

  /// 兼容旧代码引用
  String get userId => therapistId;

  bool get isRemoteImage =>
      !isPendingSync &&
      (imageUrl.startsWith('http://') || imageUrl.startsWith('https://'));

  factory MeasurementModel.fromJson(Map<String, dynamic> json) {
    final therapist = (json['therapist_name'] ?? json['therapist_id']) as String;
    return MeasurementModel(
      id: json['id'].toString(),
      therapistId: therapist,
      customerName: json['customer_name'] as String,
      jointTag: json['joint_tag'] as String,
      angleValue: (json['angle_value'] as num).toDouble(),
      imageUrl: json['image_url'] as String,
      pointStartX: (json['point_start_x'] as num).toDouble(),
      pointStartY: (json['point_start_y'] as num).toDouble(),
      pointCenterX: (json['point_center_x'] as num).toDouble(),
      pointCenterY: (json['point_center_y'] as num).toDouble(),
      pointEndX: (json['point_end_x'] as num).toDouble(),
      pointEndY: (json['point_end_y'] as num).toDouble(),
      remark: json['remark'] as String? ?? '',
      createdAt: _parseDateTime(json['created_at']),
      isPendingSync: false,
    );
  }

  static DateTime _parseDateTime(Object? value) {
    if (value is DateTime) return value.toLocal();
    return DateTime.parse(value.toString()).toLocal();
  }

  Map<String, dynamic> toInsertMap({required String therapistId}) => {
        'therapist_id': therapistId,
        'customer_name': customerName.trim(),
        'joint_tag': jointTag.trim(),
        'angle_value': angleValue,
        'image_url': imageUrl,
        'point_start_x': pointStartX,
        'point_start_y': pointStartY,
        'point_center_x': pointCenterX,
        'point_center_y': pointCenterY,
        'point_end_x': pointEndX,
        'point_end_y': pointEndY,
        'remark': remark.trim(),
      };

  Map<String, dynamic> toUpdateMap() => {
        'customer_name': customerName.trim(),
        'joint_tag': jointTag.trim(),
        'angle_value': angleValue,
        'image_url': imageUrl,
        'point_start_x': pointStartX,
        'point_start_y': pointStartY,
        'point_center_x': pointCenterX,
        'point_center_y': pointCenterY,
        'point_end_x': pointEndX,
        'point_end_y': pointEndY,
        'remark': remark.trim(),
      };

  List<double> get normalizedPoints => [
        pointStartX,
        pointStartY,
        pointCenterX,
        pointCenterY,
        pointEndX,
        pointEndY,
      ];

  MeasurementModel copyWith({
    String? customerName,
    String? jointTag,
    double? angleValue,
    String? imageUrl,
    double? pointStartX,
    double? pointStartY,
    double? pointCenterX,
    double? pointCenterY,
    double? pointEndX,
    double? pointEndY,
    String? remark,
    bool? isPendingSync,
  }) {
    return MeasurementModel(
      id: id,
      therapistId: therapistId,
      customerName: customerName ?? this.customerName,
      jointTag: jointTag ?? this.jointTag,
      angleValue: angleValue ?? this.angleValue,
      imageUrl: imageUrl ?? this.imageUrl,
      pointStartX: pointStartX ?? this.pointStartX,
      pointStartY: pointStartY ?? this.pointStartY,
      pointCenterX: pointCenterX ?? this.pointCenterX,
      pointCenterY: pointCenterY ?? this.pointCenterY,
      pointEndX: pointEndX ?? this.pointEndX,
      pointEndY: pointEndY ?? this.pointEndY,
      remark: remark ?? this.remark,
      createdAt: createdAt,
      isPendingSync: isPendingSync ?? this.isPendingSync,
    );
  }
}
