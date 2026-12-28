
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

class CustomButton extends StatelessWidget {
  // Button Content
  final String text;
  final Widget? child;

  // Dimensions
  final double width;
  final double height;
  final double borderRadius;
  final double borderWidth;

  // Colors
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final Color disabledBackgroundColor;
  final Color disabledForegroundColor;

  // Text Styling
  final TextStyle? textStyle;

  // Icons
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final double iconSpacing;

  // Button States
  final bool isLoading;
  final bool isDisabled;
  final bool isExpanded;

  // Appearance
  final double elevation;
  final EdgeInsetsGeometry? padding;
  final BorderSide? borderSide;

  // Callback
  final VoidCallback? onPressed;

  const CustomButton({
    super.key,

    // Content
    this.text = '',
    this.child,

    // Dimensions
    this.width = double.infinity,
    this.height = 46,
    this.borderRadius = 12,
    this.borderWidth = 1,

    // Colors
    this.backgroundColor = ColorsPath.buttonPrimary,
    this.foregroundColor = ColorsPath.buttonText,
    this.borderColor = Colors.transparent,
    this.disabledBackgroundColor = ColorsPath.lightGrey,
    this.disabledForegroundColor = ColorsPath.grey,

    // Text
    this.textStyle,

    // Icons
    this.prefixIcon,
    this.suffixIcon,
    this.iconSpacing = 7,

    // States
    this.isLoading = false,
    this.isDisabled = false,
    this.isExpanded = false,

    // Appearance
    this.elevation = 0,
    this.padding,
    this.borderSide,

    // Callback
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final bool disabled = isDisabled || isLoading;

    return SizedBox(
      width: width == double.infinity ? double.infinity : width.w,
      height: height > 0 ? height.h : null,

      child: ElevatedButton(
        onPressed: disabled ? null : onPressed,

        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,

          disabledBackgroundColor: disabledBackgroundColor,
          disabledForegroundColor: disabledForegroundColor,

          elevation: elevation,

          padding: padding ??
              EdgeInsets.symmetric(horizontal: 16.w),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius.r),
            side: borderSide ??
                BorderSide(
                  color: borderColor,
                  width: borderWidth,
                ),
          ),
        ),

        child: _buildButtonContent(),
      ),
    );
  }

  Widget _buildButtonContent() {
    // Loading
    if (isLoading) {
      return SizedBox(
        height: 20.h,
        width: 20.w,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: foregroundColor,
        ),
      );
    }

    // Custom Child
    if (child != null) {
      return child!;
    }

    // Expanded Button with Icons
    if (isExpanded) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (prefixIcon != null) ...[
            prefixIcon!,
            SizedBox(width: iconSpacing.w),
          ],

          Flexible(
            child: Text(
              text,
              style: textStyle ??
                  TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: foregroundColor,
                  ),
            ),
          ),

          if (suffixIcon != null) ...[
            SizedBox(width: iconSpacing.w),
            suffixIcon!,
          ],
        ],
      );
    }

    // Normal Button
    return Text(
      text,
      style: textStyle ??
          TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: foregroundColor,
          ),
    );
  }
}
