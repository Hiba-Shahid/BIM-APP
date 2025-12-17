import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Responsive design utilities for consistent layouts across devices
class ResponsiveUtils {

  /// Initialize responsive utilities
  static void init(BuildContext context, {
    Size designSize = const Size(360, 690),
    bool minTextAdapt = false,
    bool splitScreenMode = false,
  }) {
    ScreenUtil.init(
      context,
      designSize: designSize,
      minTextAdapt: minTextAdapt,
      splitScreenMode: splitScreenMode,
    );
  }

  /// Get screen width
  static double get screenWidth => 1.sw;

  /// Get screen height
  static double get screenHeight => 1.sh;

  /// Get responsive width
  static double width(double width) => width.w;

  /// Get responsive height
  static double height(double height) => height.h;

  /// Get responsive font size
  static double fontSize(double fontSize) => fontSize.sp;

  /// Get responsive radius
  static double radius(double radius) => radius.r;

  /// Get responsive spacing
  static double spacing(double spacing) => spacing.w;

  /// Check if device is tablet
  static bool get isTablet => screenWidth >= 600;

  /// Check if device is desktop
  static bool get isDesktop => screenWidth >= 1200;

  /// Check if device is mobile
  static bool get isMobile => screenWidth < 600;

  /// Get responsive padding
  static EdgeInsets padding({
    double? all,
    double? horizontal,
    double? vertical,
    double? top,
    double? bottom,
    double? left,
    double? right,
  }) {
    return EdgeInsets.only(
      top: (top ?? vertical ?? all ?? 0).h,
      bottom: (bottom ?? vertical ?? all ?? 0).h,
      left: (left ?? horizontal ?? all ?? 0).w,
      right: (right ?? horizontal ?? all ?? 0).w,
    );
  }

  /// Get responsive margin
  static EdgeInsets margin({
    double? all,
    double? horizontal,
    double? vertical,
    double? top,
    double? bottom,
    double? left,
    double? right,
  }) {
    return EdgeInsets.only(
      top: (top ?? vertical ?? all ?? 0).h,
      bottom: (bottom ?? vertical ?? all ?? 0).h,
      left: (left ?? horizontal ?? all ?? 0).w,
      right: (right ?? horizontal ?? all ?? 0).w,
    );
  }

  /// Get responsive size box
  static Widget sizedBox({double? width, double? height}) {
    return SizedBox(
      width: width?.w,
      height: height?.h,
    );
  }

  /// Get responsive container
  static Widget container({
    Widget? child,
    double? width,
    double? height,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    Color? color,
    Decoration? decoration,
    AlignmentGeometry? alignment,
  }) {
    return Container(
      width: width?.w,
      height: height?.h,
      padding: padding,
      margin: margin,
      color: color,
      decoration: decoration,
      alignment: alignment,
      child: child,
    );
  }

  /// Get responsive text style
  static TextStyle textStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? letterSpacing,
    double? height,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontSize: fontSize?.sp,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      decoration: decoration,
    );
  }

  /// Get responsive border radius
  static BorderRadius borderRadius(double radius) {
    return BorderRadius.circular(radius.r);
  }

  /// Get responsive circular border radius
  static BorderRadius circularBorder() {
    return BorderRadius.circular(50.r);
  }

  /// Get responsive card
  static Widget card({
    required Widget child,
    double? elevation,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    Color? color,
    double borderRadius = 8,
  }) {
    return Container(
      margin: margin,
      child: Card(
        elevation: elevation,
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius.r),
        ),
        child: Padding(
          padding: padding ?? ResponsiveUtils.padding(all: 16),
          child: child,
        ),
      ),
    );
  }

  /// Get responsive button
  static Widget button({
    required String text,
    required VoidCallback onPressed,
    double? width,
    double? height,
    double? fontSize,
    Color? color,
    Color? textColor,
    double borderRadius = 8,
  }) {
    return SizedBox(
      width: width?.w,
      height: height?.h ?? 48.h,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius.r),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: fontSize?.sp ?? 16.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  /// Get responsive icon button
  static Widget iconButton({
    required IconData icon,
    required VoidCallback onPressed,
    double? size,
    Color? color,
    double? padding,
  }) {
    return Padding(
      padding: EdgeInsets.all(padding?.w ?? 8.w),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: size?.w ?? 24.w,
          color: color,
        ),
      ),
    );
  }

  /// Get responsive app bar
  static PreferredSizeWidget appBar({
    required String title,
    List<Widget>? actions,
    Widget? leading,
    bool automaticallyImplyLeading = true,
    double? elevation,
    Color? backgroundColor,
    Color? foregroundColor,
  }) {
    return AppBar(
      title: Text(
        title,
        style: TextStyle(
          fontSize: 20.sp,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: actions,
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      elevation: elevation,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      toolbarHeight: 56.h,
    );
  }

  /// Get responsive list tile
  static Widget listTile({
    Widget? leading,
    required Widget title,
    Widget? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    EdgeInsetsGeometry? contentPadding,
  }) {
    return ListTile(
      leading: leading,
      title: title,
      subtitle: subtitle,
      trailing: trailing,
      onTap: onTap,
      contentPadding: contentPadding ?? ResponsiveUtils.padding(
        horizontal: 16,
        vertical: 8,
      ),
    );
  }

  /// Get responsive input decoration
  static InputDecoration inputDecoration({
    String? labelText,
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    String? errorText,
    double borderRadius = 8,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      errorText: errorText,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius.r),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius.r),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius.r),
      ),
      contentPadding: ResponsiveUtils.padding(
        horizontal: 16,
        vertical: 12,
      ),
    );
  }

  /// Get responsive grid delegate
  static SliverGridDelegate gridDelegate({
    required int crossAxisCount,
    double? childAspectRatio,
    double? crossAxisSpacing,
    double? mainAxisSpacing,
  }) {
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: crossAxisCount,
      childAspectRatio: childAspectRatio ?? 1.0,
      crossAxisSpacing: crossAxisSpacing?.w ?? 8.w,
      mainAxisSpacing: mainAxisSpacing?.h ?? 8.h,
    );
  }

  /// Get device orientation breakpoints
  static Widget orientationBuilder({
    required Widget portrait,
    required Widget landscape,
  }) {
    return OrientationBuilder(
      builder: (context, orientation) {
        return orientation == Orientation.portrait ? portrait : landscape;
      },
    );
  }

  /// Get responsive layout based on screen size
  static Widget responsiveLayout({
    required Widget mobile,
    Widget? tablet,
    Widget? desktop,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1200) {
          return desktop ?? tablet ?? mobile;
        } else if (constraints.maxWidth >= 600) {
          return tablet ?? mobile;
        } else {
          return mobile;
        }
      },
    );
  }

  /// Get adaptive columns based on screen width
  static int adaptiveColumns({
    int mobileColumns = 1,
    int tabletColumns = 2,
    int desktopColumns = 3,
  }) {
    if (isDesktop) return desktopColumns;
    if (isTablet) return tabletColumns;
    return mobileColumns;
  }

  /// Get adaptive font size based on screen size
  static double adaptiveFontSize({
    required double baseFontSize,
    double mobileScale = 1.0,
    double tabletScale = 1.1,
    double desktopScale = 1.2,
  }) {
    double scale = mobileScale;
    if (isDesktop) {
      scale = desktopScale;
    } else if (isTablet) scale = tabletScale;
    
    return (baseFontSize * scale).sp;
  }
}