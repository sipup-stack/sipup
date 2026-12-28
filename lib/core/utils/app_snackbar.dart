import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// One consistent snackbar style for the whole app (replaces raw Get.snackbar).
class AppSnackbar {
  AppSnackbar._();

  static void success(String title, String message) =>
      _show(title, message, ColorsPath.statusGreen, Icons.check_circle);

  static void error(String title, String message) =>
      _show(title, message, ColorsPath.error, Icons.error_outline);

  static void info(String title, String message) =>
      _show(title, message, ColorsPath.primary, Icons.info_outline);

  static void _show(String title, String message, Color color, IconData icon) {
    if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: ColorsPath.white,
      colorText: ColorsPath.textPrimary,
      borderColor: color.withValues(alpha: 0.35),
      borderWidth: 1,
      margin: const EdgeInsets.all(14),
      borderRadius: 16,
      icon: Icon(icon, color: color),
      duration: const Duration(seconds: 3),
    );
  }
}
