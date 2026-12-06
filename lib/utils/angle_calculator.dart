import 'dart:math';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Computes the angle (in degrees) at [vertex] formed by the two rays
/// vertex->pointA and vertex->pointB. This is the standard way to turn
/// three joint landmarks (e.g. hip, knee, ankle) into a joint angle.
class AngleCalculator {
  static double? angleAt({
    required Pose pose,
    required PoseLandmarkType pointA,
    required PoseLandmarkType vertex,
    required PoseLandmarkType pointB,
  }) {
    final a = pose.landmarks[pointA];
    final v = pose.landmarks[vertex];
    final b = pose.landmarks[pointB];
    if (a == null || v == null || b == null) return null;

    // Ignore low-confidence landmarks - avoids jittery/wrong feedback.
    const minLikelihood = 0.5;
    if (a.likelihood < minLikelihood ||
        v.likelihood < minLikelihood ||
        b.likelihood < minLikelihood) {
      return null;
    }

    final vecA = Point(a.x - v.x, a.y - v.y);
    final vecB = Point(b.x - v.x, b.y - v.y);

    final dot = vecA.x * vecB.x + vecA.y * vecB.y;
    final magA = sqrt(vecA.x * vecA.x + vecA.y * vecA.y);
    final magB = sqrt(vecB.x * vecB.x + vecB.y * vecB.y);
    if (magA == 0 || magB == 0) return null;

    final cosAngle = (dot / (magA * magB)).clamp(-1.0, 1.0);
    return acos(cosAngle) * 180 / pi;
  }

  /// Vertical deviation of a "line" (e.g. shoulder-hip) from straight-up,
  /// used for checks like "keep your back straight" where a single joint
  /// angle isn't the right measure.
  static double? tiltFromVertical({
    required Pose pose,
    required PoseLandmarkType top,
    required PoseLandmarkType bottom,
  }) {
    final t = pose.landmarks[top];
    final b = pose.landmarks[bottom];
    if (t == null || b == null) return null;
    if (t.likelihood < 0.5 || b.likelihood < 0.5) return null;

    final dx = t.x - b.x;
    final dy = t.y - b.y;
    // atan2 gives angle from vertical axis; 0 = perfectly upright.
    return (atan2(dx.abs(), dy.abs())) * 180 / pi;
  }
}
