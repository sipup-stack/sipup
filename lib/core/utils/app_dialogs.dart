import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Reusable GetX dialogs (confirm / info) in SipUp style.
class AppDialogs {
  AppDialogs._();

  static Future<bool> confirm({
    required String title,
    required String message,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool destructive = false,
  }) async {
    final result = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: ColorsPath.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w800,
            color: ColorsPath.textPrimary,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(fontSize: 12.sp, color: ColorsPath.hygieneText, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text(cancelText, style: const TextStyle(color: ColorsPath.grey)),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text(
              confirmText,
              style: TextStyle(
                color: destructive ? ColorsPath.error : ColorsPath.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  static Future<void> info({required String title, required String message}) {
    return Get.dialog<void>(
      AlertDialog(
        backgroundColor: ColorsPath.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w800,
            color: ColorsPath.textPrimary,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(fontSize: 12.sp, color: ColorsPath.hygieneText, height: 1.4),
        ),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Close')),
        ],
      ),
    );
  }
}
