import 'package:flutter/material.dart';

/// BOC: Stepper Controls
/// PURPOSE: To perform enterprise setup and registration
/// BY: Anurag Chauhan ON 16-05-2024
/// PM ID: 148845
/// [currentStep] is the current step of the stepper
/// [onNextPressed] is the callback when the next button is pressed
/// [onBackPressed] is the callback when the back button is pressed
/// [onSkipPressed] is the callback when the skip button is pressed
class StepperControls extends StatelessWidget {
  final int currentStep;
  final VoidCallback onNextPressed;
  final VoidCallback onBackPressed;
  final VoidCallback onSkipPressed;

  const StepperControls({
    Key? key,
    required this.currentStep,
    required this.onNextPressed,
    required this.onBackPressed,
    required this.onSkipPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (currentStep > 0)
            ElevatedButton(
              onPressed: onBackPressed,
              child: Text('Back'),
            ),
          ElevatedButton(
            onPressed: onNextPressed,
            child: Text(currentStep == 3 ? 'Finish' : 'Next'),
          ),
          TextButton(
            onPressed: onSkipPressed,
            child: Text('Skip'),
          ),
        ],
      ),
    );
  }
}