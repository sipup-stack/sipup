import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/custom_textfield/custom_textfield.dart';
import 'package:sipup_app/core/utils/validators.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// "Label *" / "Label (Optional)" row shown above every form field.
class FieldLabel extends StatelessWidget {
  final String text;
  final bool isRequired;
  final bool isOptional;
  final Widget? trailing;

  const FieldLabel(
    this.text, {
    super.key,
    this.isRequired = true,
    this.isOptional = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w700,
              color: ColorsPath.textPrimary,
            ),
          ),
        ),
        if (isRequired && !isOptional)
          Text(
            ' *',
            style: TextStyle(
              color: ColorsPath.error,
              fontSize: 12.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        const Spacer(),
        if (trailing != null)
          trailing!
        else if (isOptional)
          Text(
            '(Optional)',
            style: TextStyle(color: ColorsPath.hygieneText, fontSize: 10.5.sp),
          ),
      ],
    );
  }
}

/// "🇮🇳 +91 |" prefix used by every mobile-number field.
class PhonePrefix extends StatelessWidget {
  final IconData? leadingIcon;

  const PhonePrefix({super.key, this.leadingIcon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 10.w, right: 8.w),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingIcon != null)
            Icon(leadingIcon, size: 17.sp, color: ColorsPath.grey)
          else
            Text('🇮🇳', style: TextStyle(fontSize: 15.sp)),
          SizedBox(width: 6.w),
          Text(
            '+91',
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: ColorsPath.textPrimary,
            ),
          ),
          SizedBox(width: 8.w),
          Container(height: 22.h, width: 1, color: ColorsPath.border),
        ],
      ),
    );
  }
}

/// Label + [CustomTextField] in one widget (replaces the duplicated
/// `_buildField` helpers of the signup screens).
class LabeledTextField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData? icon;
  final Widget? prefix;
  final Widget? suffix;
  final Widget? labelTrailing;
  final TextInputType keyboard;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool isOptional;
  final bool isRequired;
  final bool readOnly;
  final int maxLines;
  final double height;
  final double borderRadius;

  const LabeledTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.icon,
    this.prefix,
    this.suffix,
    this.labelTrailing,
    this.keyboard = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.validator,
    this.onChanged,
    this.onTap,
    this.isOptional = false,
    this.isRequired = true,
    this.readOnly = false,
    this.maxLines = 1,
    this.height = 0,
    this.borderRadius = 15,
  });

  /// Indian mobile number field with +91 prefix, digits-only input and validation.
  factory LabeledTextField.phone({
    Key? key,
    String label = 'Mobile Number',
    String hint = 'Enter 10-digit number',
    required TextEditingController controller,
    IconData? leadingIcon,
    Widget? labelTrailing,
    Widget? suffix,
    ValueChanged<String>? onChanged,
    TextInputAction textInputAction = TextInputAction.next,
  }) {
    return LabeledTextField(
      key: key,
      label: label,
      hint: hint,
      controller: controller,
      prefix: PhonePrefix(leadingIcon: leadingIcon),
      suffix: suffix,
      labelTrailing: labelTrailing,
      keyboard: TextInputType.phone,
      textInputAction: textInputAction,
      onChanged: onChanged,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(10),
      ],
      validator: Validators.mobile,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          FieldLabel(
            label,
            isRequired: isRequired,
            isOptional: isOptional,
            trailing: labelTrailing,
          ),
          SizedBox(height: 6.h),
        ],
        CustomTextField(
          controller: controller,
          height: height,
          hintText: hint,
          keyboard: keyboard,
          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          borderRadius: borderRadius,
          horizontalPadding: 12,
          verticalPadding: 13,
          maxLine: maxLines,
          readOnly: readOnly,
          onTap: onTap,
          onChange: onChanged,
          prefixIconConstraints: BoxConstraints(minWidth: 42.w),
          prefixIcon: prefix ??
              (icon != null
                  ? Icon(icon, size: 17.sp, color: ColorsPath.grey)
                  : null),
          suffixIcon: suffix,
          inputFormatters: inputFormatters,
          validator: validator,
        ),
      ],
    );
  }
}
