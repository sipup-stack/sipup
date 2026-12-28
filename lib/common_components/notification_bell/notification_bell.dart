import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/data/repositories/account_repository.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Bell icon with the unread badge (customer, supplier and partner app bars).
class NotificationBell extends StatelessWidget {
  final Color backgroundColor;
  final Color iconColor;

  const NotificationBell({super.key, this.backgroundColor = ColorsPath.white, this.iconColor = ColorsPath.textPrimary});

  @override
  Widget build(BuildContext context) {
    final repo = AccountRepository.to;
    return GestureDetector(
      onTap: () => Get.toNamed(Routes.notifications),
      child: Container(
        width: 42.w,
        height: 42.w,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
          border: Border.all(color: ColorsPath.border),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Icon(Icons.notifications_none_rounded, color: iconColor, size: 22.sp),
            // Positioned must be the direct Stack child, so Obx goes inside it.
            Positioned(
              top: 4.h,
              right: 4.w,
              child: Obx(() {
                final n = repo.unread.value;
                if (n <= 0) return const SizedBox.shrink();
                return Container(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
                  constraints: BoxConstraints(minWidth: 16.w),
                  decoration: BoxDecoration(color: ColorsPath.error, borderRadius: BorderRadius.circular(10.r), border: Border.all(color: ColorsPath.white, width: 1.5)),
                  child: Text(n > 99 ? '99+' : '$n', textAlign: TextAlign.center, style: TextStyle(fontSize: 8.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
