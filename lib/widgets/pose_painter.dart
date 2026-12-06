import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Draws the detected skeleton on top of the live camera preview.
///
/// The tricky part: ML Kit gives landmark coordinates in the *raw camera
/// frame's* pixel space — and that frame is usually captured sideways
/// (landscape sensor) even though you're holding the phone upright. So
/// a naive width/height scale puts dots in the wrong place. This uses
/// the same rotation-aware mapping ML Kit's own example app uses: when
/// the frame is rotated 90/270, image width and height are swapped
/// before scaling.
class PosePainter extends CustomPainter {
  final List<Pose> poses;
  final Size imageSize;
  final InputImageRotation rotation;

  PosePainter({
    required this.poses,
    required this.imageSize,
    required this.rotation,
  });

  static const _connections = [
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow],
    [PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
    [PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee],
    [PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle],
    [PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee],
    [PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle],
  ];

  double _translateX(double x, Size canvasSize) {
    switch (rotation) {
      case InputImageRotation.rotation90deg:
        return x * canvasSize.width / imageSize.height;
      case InputImageRotation.rotation270deg:
        return canvasSize.width - (x * canvasSize.width / imageSize.height);
      default:
        return x * canvasSize.width / imageSize.width;
    }
  }

  double _translateY(double y, Size canvasSize) {
    switch (rotation) {
      case InputImageRotation.rotation90deg:
      case InputImageRotation.rotation270deg:
        return y * canvasSize.height / imageSize.width;
      default:
        return y * canvasSize.height / imageSize.height;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final dotPaint = Paint()
      ..color = Colors.greenAccent
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final linePaint = Paint()
      ..color = Colors.greenAccent.withOpacity(0.8)
      ..strokeWidth = 3;

    for (final pose in poses) {
      for (final landmark in pose.landmarks.values) {
        if (landmark.likelihood < 0.5) continue;
        canvas.drawCircle(
          Offset(_translateX(landmark.x, size), _translateY(landmark.y, size)),
          4,
          dotPaint,
        );
      }

      for (final pair in _connections) {
        final a = pose.landmarks[pair[0]];
        final b = pose.landmarks[pair[1]];
        if (a == null || b == null) continue;
        if (a.likelihood < 0.5 || b.likelihood < 0.5) continue;
        canvas.drawLine(
          Offset(_translateX(a.x, size), _translateY(a.y, size)),
          Offset(_translateX(b.x, size), _translateY(b.y, size)),
          linePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant PosePainter oldDelegate) => true;
}