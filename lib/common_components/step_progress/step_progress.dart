import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// "1. Details ━━ 2. Verification" progress bar for multi-step forms.
class StepProgress extends StatelessWidget {
  final int current;
  final List<String> labels;

  const StepProgress({super.key, required this.current, required this.labels});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: i <= current ? ColorsPath.primary : ColorsPath.lightBorder,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
                SizedBox(height: 5.h),
                Text(
                  '${i + 1}. ${labels[i]}',
                  style: TextStyle(
                    fontSize: 10.sp,
                    fontWeight: i == current ? FontWeight.w700 : FontWeight.w500,
                    color: i <= current ? ColorsPath.primary : ColorsPath.hintText,
                  ),
                ),
              ],
            ),
          ),
          if (i < labels.length - 1) SizedBox(width: 6.w),
        ],
      ],
    );
  }
}
