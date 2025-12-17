import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'responsive_utils.dart';

/// Custom loading animations for improved user experience
class LoadingAnimations {
  // Loading animation with simple spinner
  static Widget loadingAnimation({
    String? assetPath,
    double? width,
    double? height,
    BoxFit fit = BoxFit.contain,
  }) {
    return SizedBox(
      width: width ?? 60,
      height: height ?? 60,
      child: CircularProgressIndicator(
        strokeWidth: 3,
        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade600),
      ),
    );
  }

  // Food scanning animation
  static Widget foodScanningAnimation() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.camera_alt,
          size: 120,
          color: Colors.blue.shade600,
        ),
        ResponsiveUtils.sizedBox(height: 16),
        Text(
          'Analyzing your food...',
          style: ResponsiveUtils.textStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // Uploading animation
  static Widget uploadingAnimation({String? message}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.cloud_upload,
          size: 100,
          color: Colors.green.shade600,
        ),
        ResponsiveUtils.sizedBox(height: 16),
        Text(
          message ?? 'Uploading...',
          style: ResponsiveUtils.textStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // Success animation
  static Widget successAnimation({String? message}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.check_circle,
          size: 100,
          color: Colors.green.shade600,
        ),
        ResponsiveUtils.sizedBox(height: 16),
        Text(
          message ?? 'Success!',
          style: ResponsiveUtils.textStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.green.shade600,
          ),
        ),
      ],
    );
  }

  // Error animation
  static Widget errorAnimation({String? message}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.error_outline,
          size: 100,
          color: Colors.red.shade600,
        ),
        ResponsiveUtils.sizedBox(height: 16),
        Text(
          message ?? 'Error occurred',
          style: ResponsiveUtils.textStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.red.shade600,
          ),
        ),
      ],
    );
  }

  // Empty state animation
  static Widget emptyStateAnimation({String? message}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(
            color: Colors.grey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(75),
          ),
          child: Icon(
            Icons.inbox_outlined,
            size: 60,
            color: Colors.grey[400],
          ),
        ),
        ResponsiveUtils.sizedBox(height: 16),
        Text(
          message ?? 'No data found',
          style: ResponsiveUtils.textStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  // Pulse animation
  static Widget pulseAnimation({
    required Widget child,
    Duration duration = const Duration(milliseconds: 1500),
  }) {
    return AnimatedContainer(
      duration: duration,
      child: child,
    );
  }

  // Breathing animation
  static Widget breathingAnimation({
    required Widget child,
    Duration duration = const Duration(milliseconds: 2000),
  }) {
    return AnimatedContainer(
      duration: duration,
      child: child,
    );
  }
}

/// Enhanced image widget with caching and error handling
class EnhancedImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final BorderRadius? borderRadius;

  const EnhancedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit,
    this.placeholder,
    this.errorWidget,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        width: width,
        height: height,
        fit: fit ?? BoxFit.cover,
        placeholder: (context, url) =>
            placeholder ??
            Container(
              width: width,
              height: height,
              color: Colors.grey[200],
              child: LoadingAnimations.loadingAnimation(),
            ),
        errorWidget: (context, url, error) =>
            errorWidget ??
            Container(
              width: width,
              height: height,
              color: Colors.grey[200],
              child: Icon(
                Icons.error_outline,
                color: Colors.grey[400],
                size: 24,
              ),
            ),
      ),
    );
  }
}

/// Enhanced button with loading state and animations
class EnhancedButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isDisabled;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? textColor;
  final EdgeInsets? padding;
  final double? fontSize;
  final BorderRadius? borderRadius;

  const EnhancedButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.isDisabled = false,
    this.icon,
    this.backgroundColor,
    this.textColor,
    this.padding,
    this.fontSize,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final bool isButtonDisabled = isDisabled || isLoading || onPressed == null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: ElevatedButton(
        onPressed: isButtonDisabled ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? Theme.of(context).primaryColor,
          foregroundColor: textColor ?? Colors.white,
          padding: padding ??
              const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius ?? BorderRadius.circular(8),
          ),
          elevation: isButtonDisabled ? 0 : 2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              SizedBox(
                width: 20,
                height: 20,
                child: LoadingAnimations.loadingAnimation(),
              )
            else if (icon != null) ...[
              Icon(
                icon,
                size: 18,
              ),
              ResponsiveUtils.sizedBox(width: 8),
            ],
            if (!isLoading)
              Text(
                text,
                style: ResponsiveUtils.textStyle(
                  fontSize: fontSize ?? 16,
                  fontWeight: FontWeight.w500,
                  color: textColor ?? Colors.white,
                ),
              ),
            if (isLoading) ...[
              ResponsiveUtils.sizedBox(width: 8),
              Text(
                'Loading...',
                style: ResponsiveUtils.textStyle(
                  fontSize: fontSize ?? 16,
                  fontWeight: FontWeight.w500,
                  color: textColor ?? Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Enhanced card with consistent styling
class EnhancedCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final Color? backgroundColor;
  final double? elevation;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;

  const EnhancedCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.backgroundColor,
    this.elevation,
    this.borderRadius,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      child: Card(
        color: backgroundColor,
        elevation: elevation ?? 2,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius ?? BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius ?? BorderRadius.circular(12),
          child: Padding(
            padding: padding ?? const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Enhanced text field with consistent styling
class EnhancedTextField extends StatelessWidget {
  final String? labelText;
  final String? hintText;
  final TextEditingController? controller;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final String? Function(String?)? validator;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final int? maxLines;
  final bool enabled;

  const EnhancedTextField({
    super.key,
    this.labelText,
    this.hintText,
    this.controller,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
    this.validator,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLines = 1,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      onChanged: onChanged,
      validator: validator,
      maxLines: maxLines,
      enabled: enabled,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Theme.of(context).primaryColor),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red.shade300),
        ),
        filled: true,
        fillColor: enabled ? Colors.white : Colors.grey.shade100,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }
}
