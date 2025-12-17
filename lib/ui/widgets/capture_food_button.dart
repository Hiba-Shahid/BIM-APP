import 'package:flutter/material.dart';

class CaptureFoodButton extends StatelessWidget {
  final VoidCallback? onTap;
  final bool isFloating;

  const CaptureFoodButton({
    super.key,
    this.onTap,
    this.isFloating = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    if (isFloating) {
      return FloatingActionButton.extended(
        onPressed: onTap,
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 8,
        icon: const Icon(Icons.camera_alt_outlined),
        label: const Text(
          'Capture Food',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      );
    }
    
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.camera_alt_outlined),
        label: const Text(
          'Capture Food',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
          shadowColor: theme.colorScheme.primary.withOpacity(0.35),
        ),
      ),
    );
  }
}