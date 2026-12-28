import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Bottom sheet that shows everything about a card (order, product, …) with
/// nothing cut off. [bottom] holds an optional action button.
class DetailSheet extends StatelessWidget {
  final String title;
  final Widget? badge;
  final List<Widget> children;
  final Widget? bottom;

  const DetailSheet({super.key, required this.title, this.badge, required this.children, this.bottom});

  static void show(DetailSheet sheet) {
    Get.bottomSheet<void>(sheet, isScrollControlled: true, backgroundColor: Colors.transparent);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: Get.height * 0.88),
      decoration: BoxDecoration(
        color: ColorsPath.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 10.h),
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(color: ColorsPath.lightGrey, borderRadius: BorderRadius.circular(4.r)),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(18.w, 12.h, 8.w, 6.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(title, style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                  ),
                  if (badge != null) ...[SizedBox(width: 8.w), badge!],
                  IconButton(onPressed: () => Get.back<void>(), icon: const Icon(Icons.close, color: ColorsPath.grey), tooltip: 'Close'),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(18.w, 2.h, 18.w, 16.h),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              ),
            ),
            if (bottom != null) Padding(padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 14.h), child: bottom),
          ],
        ),
      ),
    );
  }
}

/// "Label" above its full value, with an icon and an optional action (e.g. call).
class DetailLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  const DetailLine({super.key, required this.icon, required this.label, required this.value, this.trailing});

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 7.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17.sp, color: ColorsPath.primary),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey)),
                Text(value, style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w600, color: ColorsPath.textPrimary, height: 1.35)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
