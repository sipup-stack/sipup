import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Round white icon button (back / help / menu) used in every header.
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final Color iconColor;
  final Color backgroundColor;
  final bool bordered;
  final String? tooltip;

  const CircleIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 42,
    this.iconColor = ColorsPath.textPrimary,
    this.backgroundColor = ColorsPath.white,
    this.bordered = true,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: backgroundColor,
      shape: CircleBorder(
        side: bordered
            ? const BorderSide(color: ColorsPath.border)
            : BorderSide.none,
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          height: size.w,
          width: size.w,
          child: Icon(icon, size: (size * 0.48).sp, color: iconColor),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// Standard screen header: back button + (eyebrow) title + subtitle + trailing.
class AppHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? eyebrow;
  final bool showBack;
  final VoidCallback? onBack;
  final Widget? trailing;
  final Color? backgroundColor;
  final double titleSize;

  const AppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.showBack = true,
    this.onBack,
    this.trailing,
    this.backgroundColor,
    this.titleSize = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 8.h),
      child: Row(
        children: [
          if (showBack) ...[
            CircleIconButton(
              icon: Icons.arrow_back,
              onTap: onBack ?? () => Get.back<void>(),
              tooltip: 'Back',
            ),
            SizedBox(width: 12.w),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (eyebrow != null)
                  Text(
                    eyebrow!,
                    style: TextStyle(
                      color: ColorsPath.primary,
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ColorsPath.textPrimary,
                    fontSize: titleSize.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ColorsPath.grey,
                      fontSize: 10.5.sp,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            SizedBox(width: 8.w),
            trailing!,
          ],
        ],
      ),
    );
  }
}
