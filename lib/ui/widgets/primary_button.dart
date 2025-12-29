import 'package:flutter/material.dart';

class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final ButtonType type;
  final bool expanded;
  final IconData? icon;

  const PrimaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.type = ButtonType.filled,
    this.expanded = true,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    Widget button;
    
    switch (type) {
      case ButtonType.filled:
        button = ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          child: _buildChild(theme),
        );
        break;
      case ButtonType.tonal:
        button = FilledButton.tonal(
          onPressed: isLoading ? null : onPressed,
          child: _buildChild(theme),
        );
        break;
      case ButtonType.outlined:
        button = OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          child: _buildChild(theme),
        );
        break;
      case ButtonType.text:
        button = TextButton(
          onPressed: isLoading ? null : onPressed,
          child: _buildChild(theme),
        );
        break;
    }

    return expanded 
      ? SizedBox(width: double.infinity, child: button)
      : button;
  }

  Widget _buildChild(ThemeData theme) {
    if (isLoading) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(
                type == ButtonType.filled
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(text, style: theme.textTheme.labelLarge),
        ],
      );
    }
    
    if (icon != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: theme.iconTheme.color),
          const SizedBox(width: 8),
          Text(text, style: theme.textTheme.labelLarge),
        ],
      );
    }

    return Text(text, style: theme.textTheme.labelLarge);
  }
}

enum ButtonType {
  filled,
  tonal,
  outlined,
  text,
}