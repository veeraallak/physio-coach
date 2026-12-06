import 'package:flutter/material.dart';
import 'screens/exercise_selection_screen.dart';

void main() {
  runApp(const PhysioCoachApp());
}

class PhysioCoachApp extends StatelessWidget {
  const PhysioCoachApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Physio Coach',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.teal,
        useMaterial3: true,
      ),
      home: const ExerciseSelectionScreen(),
    );
  }
}
