
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

class CustomTextField extends StatelessWidget {
  // Controller & Focus
  final TextEditingController controller;
  final FocusNode? focusNode;

  // Dimensions
  final double width;
  final double height;
  final double borderRadius;
  final double borderWidth;

  // Text Properties
  final String? hintText;
  final TextStyle? textStyle;
  final TextStyle? hintStyle;
  final TextAlign textAlign;
  final TextInputType keyboard;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final bool showCursor;

  // Icons
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final BoxConstraints? prefixIconConstraints;
  final BoxConstraints? suffixIconConstraints;

  // Colors
  final Color fillColor;
  final Color textColor;
  final Color hintColor;
  final Color borderColor;
  final Color focusedBorderColor;
  final Color errorBorderColor;
  final Color disabledBorderColor;
  final Color cursorColor;

  // Padding
  final double verticalPadding;
  final double horizontalPadding;

  // Input Configuration
  final int maxLine;
  final int minLine;
  final int? maxLength;
  final bool showCounter;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final bool expands;
  final bool filled;
  final bool isPassword;
  final bool passVisible;

  // Validation & Formatting
  final String? Function(String?)? validator;
  final String? allowCharacter;
  final List<TextInputFormatter>? inputFormatters;

  // Callbacks
  final ValueChanged<String>? onChange;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final VoidCallback? onTapEye;

  const CustomTextField({
    super.key,
    required this.controller,

    // Dimensions
    this.width = 0,
    this.height = 0,
    this.borderRadius = 12,
    this.borderWidth = 1,

    // Text
    this.hintText,
    this.textStyle,
    this.hintStyle,
    this.textAlign = TextAlign.start,
    this.keyboard = TextInputType.text,
    this.textInputAction = TextInputAction.done,
    this.textCapitalization = TextCapitalization.none,
    this.showCursor = true,

    // Icons
    this.prefixIcon,
    this.suffixIcon,
    this.prefixIconConstraints,
    this.suffixIconConstraints,

    // Colors
    this.fillColor = ColorsPath.white,
    this.textColor = ColorsPath.textPrimary,
    this.hintColor = ColorsPath.hintText,
    this.borderColor = ColorsPath.border,
    this.focusedBorderColor = ColorsPath.primary,
    this.errorBorderColor = ColorsPath.error,
    this.disabledBorderColor = ColorsPath.lightBorder,
    this.cursorColor = ColorsPath.primary,

    // Padding
    this.verticalPadding = 12,
    this.horizontalPadding = 12,

    // Input
    this.maxLine = 1,
    this.minLine = 1,
    this.maxLength,
    this.showCounter = false,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.expands = false,
    this.filled = true,
    this.isPassword = false,
    this.passVisible = true,

    // Validation
    this.validator,
    this.allowCharacter,
    this.inputFormatters,

    // Focus & Callbacks
    this.focusNode,
    this.onChange,
    this.onSubmitted,
    this.onTap,
    this.onTapEye,
  });

  OutlineInputBorder _buildBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(borderRadius.r),
      borderSide: BorderSide(
        color: color,
        width: borderWidth,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatters = <TextInputFormatter>[
      if (allowCharacter != null)
        FilteringTextInputFormatter.allow(
          RegExp(allowCharacter!),
        ),
      ...?inputFormatters,
    ];

    return SizedBox(
      width: width == 0 ? null : width.w,
      height: height == 0 ? null : height.h,
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,

        // Input
        keyboardType: keyboard,
        textInputAction: textInputAction,
        textCapitalization: textCapitalization,
        textAlign: textAlign,

        // Lines
        maxLines: expands ? null : maxLine,
        minLines: expands ? null : minLine,
        expands: expands,

        // Length
        maxLength: maxLength,
        maxLengthEnforcement: MaxLengthEnforcement.enforced,

        // States
        autofocus: autofocus,
        enabled: enabled,
        readOnly: readOnly,
        showCursor: showCursor,
        obscureText: isPassword && !passVisible,

        // Formatting
        inputFormatters: formatters,

        // Validation
        validator: validator,

        // Callbacks
        onChanged: onChange,
        onFieldSubmitted: onSubmitted,
        onTap: onTap,

        cursorColor: cursorColor,

        style: textStyle ??
            TextStyle(
              fontSize: 14.sp,
              color: textColor,
            ),

        decoration: InputDecoration(
          hintText: hintText,

          hintStyle: hintStyle ??
              TextStyle(
                fontSize: 12.sp,
                color: hintColor,
              ),

          // Icons
          prefixIcon: prefixIcon,
          prefixIconConstraints: prefixIconConstraints,

          suffixIcon: isPassword
              ? IconButton(
                  onPressed: onTapEye,
                  icon: Icon(
                    passVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20.sp,
                    color: ColorsPath.grey,
                  ),
                )
              : suffixIcon,

          suffixIconConstraints: suffixIconConstraints,

          // Background
          filled: filled,
          fillColor: fillColor,

          // Counter
          counterText: showCounter ? null : '',

          counterStyle: TextStyle(
            fontSize: 10.sp,
            color: ColorsPath.grey,
          ),

          // Error
          errorStyle: TextStyle(
            fontSize: 11.sp,
            color: ColorsPath.error,
          ),

          // Padding
          contentPadding: REdgeInsets.symmetric(
            vertical: verticalPadding,
            horizontal: horizontalPadding,
          ),

          // Borders
          border: _buildBorder(borderColor),
          enabledBorder: _buildBorder(borderColor),
          focusedBorder: _buildBorder(focusedBorderColor),
          errorBorder: _buildBorder(errorBorderColor),
          focusedErrorBorder: _buildBorder(errorBorderColor),
          disabledBorder: _buildBorder(disabledBorderColor),
        ),
      ),
    );
  }
}
