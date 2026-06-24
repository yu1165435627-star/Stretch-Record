import 'package:bodyflex_meter/core/utils/angle_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calculateAngle returns 90 degrees for perpendicular vectors', () {
    const start = Offset(0, -1);
    const center = Offset(0, 0);
    const end = Offset(1, 0);

    final angle = AngleCalculator.calculateAngle(start, center, end);
    expect(angle, closeTo(90.0, 0.1));
  });

  test('calculateAngle returns 180 degrees for straight line', () {
    const start = Offset(-1, 0);
    const center = Offset(0, 0);
    const end = Offset(1, 0);

    final angle = AngleCalculator.calculateAngle(start, center, end);
    expect(angle, closeTo(180.0, 0.1));
  });
}
