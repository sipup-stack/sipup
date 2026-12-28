import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/status_badge/status_badge.dart';

/// Tinted note box (info / warning / success / error) with optional title.
class InfoNote extends StatelessWidget {
  final String message;
  final String? title;
  final BadgeTone tone;
  final IconData? icon;

  const InfoNote(
    this.message, {
    super.key,
    this.title,
    this.tone = BadgeTone.info,
    this.icon,
  });

  IconData get _defaultIcon {
    switch (tone) {
      case BadgeTone.success:
        return Icons.verified_user_outlined;
      case BadgeTone.warning:
      case BadgeTone.error:
        return Icons.error_outline;
      default:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? _defaultIcon, color: tone.foreground, size: 18.sp),
          SizedBox(width: 9.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      color: tone.foreground,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 3.h),
                ],
                Text(
                  message,
                  style: TextStyle(
                    color: tone.foreground,
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
