import 'package:flutter/material.dart';

class ProgressIndicator extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const ProgressIndicator({
    super.key,
    required this.currentStep,
    required this.totalSteps,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalSteps, (index) {
        final isActive = index < currentStep;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: isActive 
              ? theme.colorScheme.primary
              : const Color(0xFF777777).withOpacity(0.3), // Helper text color
            shape: BoxShape.circle,
            boxShadow: isActive ? [
              BoxShadow(
                color: theme.colorScheme.primary.withOpacity(0.3),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ] : null,
          ),
        );
      }),
    );
  }
}