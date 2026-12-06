import 'package:flutter/material.dart';

class FeedbackBanner extends StatelessWidget {
  final String? feedbackMessage;
  final int repCount;
  final int targetReps;

  const FeedbackBanner({
    super.key,
    required this.feedbackMessage,
    required this.repCount,
    required this.targetReps,
  });

  @override
  Widget build(BuildContext context) {
    final isGood = feedbackMessage == null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: isGood
                ? Colors.green.withOpacity(0.85)
                : Colors.orange.withOpacity(0.9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            feedbackMessage ?? 'Good form — keep going',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Reps: $repCount / $targetReps',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
            shadows: [Shadow(blurRadius: 4, color: Colors.black)],
          ),
        ),
      ],
    );
  }
}
