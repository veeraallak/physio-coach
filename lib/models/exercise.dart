import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../../../utils/angle_calculator.dart';

/// One measurable rule for "correct form", e.g. "knee angle must be
/// between 70-100 degrees at the bottom of a squat".
class AngleRule {
  final String id;
  final PoseLandmarkType pointA;
  final PoseLandmarkType vertex;
  final PoseLandmarkType pointB;
  final double minAngle;
  final double maxAngle;
  final String tooLowFeedback;
  final String tooHighFeedback;

  const AngleRule({
    required this.id,
    required this.pointA,
    required this.vertex,
    required this.pointB,
    required this.minAngle,
    required this.maxAngle,
    required this.tooLowFeedback,
    required this.tooHighFeedback,
  });

  /// Returns null if in range (correct form), otherwise the feedback string.
  String? evaluate(Pose pose) {
    final angle = AngleCalculator.angleAt(
      pose: pose,
      pointA: pointA,
      vertex: vertex,
      pointB: pointB,
    );
    if (angle == null) return null; // can't see the joint clearly, skip
    if (angle < minAngle) return tooLowFeedback;
    if (angle > maxAngle) return tooHighFeedback;
    return null;
  }
}

class Exercise {
  final String name;
  final String description;
  final String setupInstructions;
  final List<AngleRule> rules;
  final int targetReps;

  const Exercise({
    required this.name,
    required this.description,
    required this.setupInstructions,
    required this.rules,
    this.targetReps = 10,
  });
}

/// The exercise library. Angle thresholds here are reasonable starting
/// points based on general physio guidance - tune them against
/// REHAB24-6 ground truth before you trust them for a real demo.
class ExerciseLibrary {
  static final squat = Exercise(
    name: 'Bodyweight Squat',
    description: 'Standing squat, checking knee bend and back angle.',
    setupInstructions:
        'Prop your phone about 2m away, waist height, so your full body '
        'is visible from the side.',
    targetReps: 10,
    rules: [
      AngleRule(
        id: 'knee_bend',
        pointA: PoseLandmarkType.leftHip,
        vertex: PoseLandmarkType.leftKnee,
        pointB: PoseLandmarkType.leftAnkle,
        minAngle: 70,
        maxAngle: 170,
        tooLowFeedback: 'Don\'t squat too deep — ease up a little',
        tooHighFeedback: 'Bend your knees more',
      ),
      AngleRule(
        id: 'back_angle',
        pointA: PoseLandmarkType.leftShoulder,
        vertex: PoseLandmarkType.leftHip,
        pointB: PoseLandmarkType.leftKnee,
        minAngle: 100,
        maxAngle: 180,
        tooLowFeedback: 'Keep your back straighter, don\'t lean forward',
        tooHighFeedback: 'Good posture',
      ),
    ],
  );

  static final kneeRaise = Exercise(
    name: 'Straight Leg / Knee Raise',
    description: 'Seated or lying knee raise, checking lift height and knee lock.',
    setupInstructions:
        'Sit sideways to the camera on a chair or mat so your whole leg '
        'is in frame.',
    targetReps: 12,
    rules: [
      AngleRule(
        id: 'hip_lift',
        pointA: PoseLandmarkType.leftShoulder,
        vertex: PoseLandmarkType.leftHip,
        pointB: PoseLandmarkType.leftKnee,
        minAngle: 0,
        maxAngle: 140,
        tooLowFeedback: 'Good height',
        tooHighFeedback: 'Raise your knee higher',
      ),
      AngleRule(
        id: 'knee_lock',
        pointA: PoseLandmarkType.leftHip,
        vertex: PoseLandmarkType.leftKnee,
        pointB: PoseLandmarkType.leftAnkle,
        minAngle: 150,
        maxAngle: 180,
        tooLowFeedback: 'Keep your leg straighter, don\'t bend the knee',
        tooHighFeedback: 'Good, leg is straight',
      ),
    ],
  );

  static final backStretch = Exercise(
    name: 'Standing Back Straighten',
    description: 'Standing posture check for back/shoulder alignment.',
    setupInstructions:
        'Stand facing sideways to the camera, full body visible, arms relaxed.',
    targetReps: 1,
    rules: [
      AngleRule(
        id: 'spine_alignment',
        pointA: PoseLandmarkType.leftShoulder,
        vertex: PoseLandmarkType.leftHip,
        pointB: PoseLandmarkType.leftAnkle,
        minAngle: 165,
        maxAngle: 180,
        tooLowFeedback: 'Straighten your back, stand tall',
        tooHighFeedback: 'Good posture',
      ),
    ],
  );

  static List<Exercise> all() => [squat, kneeRaise, backStretch];
}
