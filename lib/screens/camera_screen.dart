import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../models/exercise.dart';
import '../utils/angle_calculator.dart';
import '../widgets/pose_painter.dart';
import '../widgets/feedback_banner.dart';
import '../widgets/duration_tracker.dart';

class CameraScreen extends StatefulWidget {
  final Exercise exercise;
  const CameraScreen({super.key, required this.exercise});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  late final PoseDetector _poseDetector;
  bool _isBusy = false;
  List<Pose> _poses = [];
  Size _imageSize = Size.zero;
  InputImageRotation _rotation = InputImageRotation.rotation0deg;
  String? _feedbackMessage;
  int _repCount = 0;

  // Very simple rep counter: watches the primary rule's underlying angle
  // and counts a rep on a down->up (or up->down) crossing. Good enough
  // for a demo; swap for a smarter state machine once you tune per-exercise.
  bool _inDownPhase = false;

  final Stopwatch _stopwatch = Stopwatch();
  Timer? _tickTimer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _poseDetector = PoseDetector(
      options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
    );
    _initCamera();

    _stopwatch.start();
    // Redraw once a second so the on-screen timer counts up live.
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsed = _stopwatch.elapsed);
    });
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    // Front camera so the person can see themselves while exercising —
    // no one to prop the phone and step back for them at home.
    final camera = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    await controller.initialize();
    if (!mounted) return;

    setState(() => _controller = controller);
    controller.startImageStream(_processCameraImage);
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isBusy) return;
    _isBusy = true;

    try {
      final inputImage = _buildInputImage(image);
      if (inputImage != null) {
        final poses = await _poseDetector.processImage(inputImage);
        if (mounted) {
          setState(() {
            _poses = poses;
            _imageSize = Size(image.width.toDouble(), image.height.toDouble());
          });
          if (poses.isNotEmpty) {
            _evaluateForm(poses.first);
          }
        }
      }
    } catch (e) {
      debugPrint('Pose detection error: $e');
    } finally {
      _isBusy = false;
    }
  }

  InputImage? _buildInputImage(CameraImage image) {
    final camera = _controller!.description;
    final sensorOrientation = camera.sensorOrientation;

    InputImageRotation? rotation;
    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    } else if (Platform.isAndroid) {
      // Simplified: assumes portrait, back camera, default device rotation.
      // For a production app, combine with the device's current rotation
      // via NativeDeviceOrientationCommunicator or similar.
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    }
    if (rotation == null) return null;
    _rotation = rotation; // stashed so the painter can align dots correctly

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    if (Platform.isAndroid && format != InputImageFormat.nv21) return null;
    if (Platform.isIOS && format != InputImageFormat.bgra8888) return null;

    // Android nv21/iOS bgra8888 delivered as a single plane by camera
    // when using the format groups set above.
    final plane = image.planes.first;

    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  void _evaluateForm(Pose pose) {
    String? activeFeedback;
    for (final rule in widget.exercise.rules) {
      final feedback = rule.evaluate(pose);
      if (feedback != null) {
        activeFeedback = feedback;
        break; // show one cue at a time so it's not overwhelming
      }
    }

    // Simple rep counting off the first rule as the "primary" movement.
    if (widget.exercise.rules.isNotEmpty) {
      final primary = widget.exercise.rules.first;
      final angle = AngleCalculator.angleAt(
        pose: pose,
        pointA: primary.pointA,
        vertex: primary.vertex,
        pointB: primary.pointB,
      );
      if (angle != null) {
        final midpoint = (primary.minAngle + primary.maxAngle) / 2;
        if (angle < midpoint && !_inDownPhase) {
          _inDownPhase = true;
        } else if (angle >= midpoint && _inDownPhase) {
          _inDownPhase = false;
          _repCount++;
        }
      }
    }

    setState(() => _feedbackMessage = activeFeedback);
  }

  @override
  void dispose() {
    _stopwatch.stop();
    _tickTimer?.cancel();
    _controller?.dispose();
    _poseDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final isFrontCamera =
        controller.description.lensDirection == CameraLensDirection.front;

    // Preview + skeleton overlay are flipped together as one unit for the
    // front camera, so it behaves like a normal mirror (your right hand
    // moves on the right side of the screen) and the dots stay locked to
    // the body instead of fighting a separate mirror calculation.
    Widget previewAndOverlay = Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(controller),
        if (_imageSize != Size.zero)
          CustomPaint(
            painter: PosePainter(
              poses: _poses,
              imageSize: _imageSize,
              rotation: _rotation,
            ),
          ),
      ],
    );

    if (isFrontCamera) {
      previewAndOverlay = Transform(
        alignment: Alignment.center,
        transform: Matrix4.rotationY(pi),
        child: previewAndOverlay,
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.exercise.name)),
      body: Stack(
        fit: StackFit.expand,
        children: [
          previewAndOverlay,
          Positioned(
            top: 16,
            right: 16,
            child: DurationTracker(elapsed: _elapsed),
          ),
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: FeedbackBanner(
              feedbackMessage: _feedbackMessage,
              repCount: _repCount,
              targetReps: widget.exercise.targetReps,
            ),
          ),
        ],
      ),
    );
  }
}