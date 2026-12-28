import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

enum BadgeTone { info, success, warning, error, neutral, violet }

extension BadgeToneColors on BadgeTone {
  Color get foreground {
    switch (this) {
      case BadgeTone.info:
        return ColorsPath.primary;
      case BadgeTone.success:
        return ColorsPath.statusGreen;
      case BadgeTone.warning:
        return ColorsPath.warningText;
      case BadgeTone.error:
        return ColorsPath.error;
      case BadgeTone.neutral:
        return ColorsPath.grey;
      case BadgeTone.violet:
        return ColorsPath.violet;
    }
  }

  Color get background {
    switch (this) {
      case BadgeTone.info:
        return ColorsPath.pillBackground;
      case BadgeTone.success:
        return ColorsPath.statusGreenBackground;
      case BadgeTone.warning:
        return ColorsPath.warningBackground;
      case BadgeTone.error:
        return ColorsPath.errorBackground;
      case BadgeTone.neutral:
        return ColorsPath.benefitsBackground;
      case BadgeTone.violet:
        return ColorsPath.violetBackground;
    }
  }
}

/// Small rounded status pill ("On the way", "Delivered", "MANDATORY"...).
class StatusBadge extends StatelessWidget {
  final String text;
  final BadgeTone tone;
  final IconData? icon;
  final double fontSize;

  const StatusBadge(
    this.text, {
    super.key,
    this.tone = BadgeTone.info,
    this.icon,
    this.fontSize = 9.5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: (fontSize + 2).sp, color: tone.foreground),
            SizedBox(width: 4.w),
          ],
          Text(
            text,
            style: TextStyle(
              color: tone.foreground,
              fontSize: fontSize.sp,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
