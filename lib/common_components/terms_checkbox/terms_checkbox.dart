import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Checkbox + rich agreement text (whole text is tappable).
class TermsCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  /// Text pieces. Use [TermsCheckbox.link] for highlighted parts.
  final List<TextSpan> spans;

  const TermsCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.spans,
  });

  static TextSpan link(String text) => TextSpan(
        text: text,
        style: const TextStyle(
          color: ColorsPath.primary,
          fontWeight: FontWeight.w800,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 22.w,
          height: 22.w,
          child: Checkbox(
            value: value,
            activeColor: ColorsPath.primary,
            side: const BorderSide(color: ColorsPath.border, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5.r)),
            onChanged: (checked) => onChanged(checked ?? false),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(!value),
            child: Padding(
              padding: EdgeInsets.only(top: 2.h),
              child: Text.rich(
                TextSpan(
                  style: TextStyle(
                    color: ColorsPath.hygieneText,
                    fontSize: 10.5.sp,
                    height: 1.4,
                  ),
                  children: spans,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
