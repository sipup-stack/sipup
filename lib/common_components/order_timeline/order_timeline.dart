import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// One row of [OrderTimeline].
class TimelineStep {
  final String title;
  final String subtitle;
  final DateTime? at;
  final bool done;
  final bool current;

  const TimelineStep({required this.title, this.subtitle = '', this.at, this.done = false, this.current = false});
}

/// Flipkart-style vertical order status: green dots and line for the steps
/// already reached, the current step highlighted, the rest grey.
class OrderTimeline extends StatelessWidget {
  final List<TimelineStep> steps;

  /// Red cross on the last reached step (cancelled / rejected orders).
  final bool cancelled;

  const OrderTimeline({super.key, required this.steps, this.cancelled = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++) _row(steps[i], isLast: i == steps.length - 1, nextDone: i + 1 < steps.length && steps[i + 1].done),
      ],
    );
  }

  Widget _row(TimelineStep step, {required bool isLast, required bool nextDone}) {
    final red = cancelled && step.current;
    final color = red ? ColorsPath.error : step.done ? ColorsPath.statusGreen : ColorsPath.lightGrey;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 26.w,
            child: Column(
              children: [
                Container(
                  width: 20.w,
                  height: 20.w,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: step.current && !red ? [BoxShadow(color: ColorsPath.statusGreen.withValues(alpha: 0.35), blurRadius: 8, spreadRadius: 2)] : null,
                  ),
                  child: Icon(
                    red ? Icons.close : step.done ? Icons.check : Icons.circle,
                    size: step.done || red ? 13.sp : 6.sp,
                    color: ColorsPath.white,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2.5.w,
                      margin: EdgeInsets.symmetric(vertical: 2.h),
                      color: nextDone ? ColorsPath.statusGreen : ColorsPath.lightGrey,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          step.title,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: step.current ? FontWeight.w800 : FontWeight.w600,
                            color: step.done || step.current ? ColorsPath.textPrimary : ColorsPath.grey,
                          ),
                        ),
                      ),
                      if (step.at != null)
                        Text(DateLabels.relative(step.at!.toLocal()), style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
                    ],
                  ),
                  if (step.subtitle.isNotEmpty) ...[
                    SizedBox(height: 2.h),
                    Text(step.subtitle, style: TextStyle(fontSize: 11.sp, color: ColorsPath.textSecondary, height: 1.3)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
