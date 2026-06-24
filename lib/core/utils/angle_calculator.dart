import 'dart:math' as math;
import 'dart:ui';

class AngleCalculator {
  AngleCalculator._();

  static double calculateAngle(Offset a, Offset b, Offset c) {
    final v1 = Offset(a.dx - b.dx, a.dy - b.dy);
    final v2 = Offset(c.dx - b.dx, c.dy - b.dy);

    final dotProduct = (v1.dx * v2.dx) + (v1.dy * v2.dy);
    final magnitude1 = math.sqrt((v1.dx * v1.dx) + (v1.dy * v1.dy));
    final magnitude2 = math.sqrt((v2.dx * v2.dx) + (v2.dy * v2.dy));

    if (magnitude1 == 0 || magnitude2 == 0) return 0.0;

    var cosTheta = dotProduct / (magnitude1 * magnitude2);
    cosTheta = cosTheta.clamp(-1.0, 1.0);

    final radians = math.acos(cosTheta);
    return radians * (180.0 / math.pi);
  }
}
