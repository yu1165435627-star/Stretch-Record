import 'package:bodyflex_meter/models/measurement_model.dart';
import 'package:bodyflex_meter/models/results_filter.dart';
import 'package:flutter_test/flutter_test.dart';

MeasurementModel _sample({
  required String id,
  required String customerName,
  required String jointTag,
  required String remark,
}) {
  return MeasurementModel(
    id: id,
    therapistId: 'u1',
    customerName: customerName,
    jointTag: jointTag,
    angleValue: 90,
    imageUrl: 'https://example.com/$id.jpg',
    pointStartX: 0.1,
    pointStartY: 0.2,
    pointCenterX: 0.3,
    pointCenterY: 0.4,
    pointEndX: 0.5,
    pointEndY: 0.6,
    remark: remark,
    createdAt: DateTime(2026, 6, 3),
  );
}

void main() {
  final items = [
    _sample(
      id: '1',
      customerName: '于成',
      jointTag: '直腿抬高右',
      remark: '感到明显对抗',
    ),
    _sample(
      id: '2',
      customerName: '张三',
      jointTag: '肩关节外展',
      remark: '无疼痛',
    ),
  ];

  test('filter by customer name', () {
    const filter = ResultsFilter(selectedCustomer: '于成');
    expect(filter.applyTo(items).length, 1);
    expect(filter.applyTo(items).first.customerName, '于成');
  });

  test('filter by search query across fields', () {
    const filter = ResultsFilter(searchQuery: '肩关节');
    expect(filter.applyTo(items).length, 1);
    expect(filter.applyTo(items).first.jointTag, '肩关节外展');
  });

  test('combined customer and search filter', () {
    const filter = ResultsFilter(
      selectedCustomer: '于成',
      searchQuery: '对抗',
    );
    expect(filter.applyTo(items).length, 1);
  });
}
