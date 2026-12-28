import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/motion/motion.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// The SipUp primary CTA (blue → aqua gradient pill) used across the app.
/// Replaces the 6 hand-built gradient buttons that existed earlier.
///
/// Pass raw design numbers (e.g. `height: 48`) – scaling is applied inside.
class GradientButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double height;
  final double borderRadius;
  final double fontSize;
  final IconData? icon;
  final Widget? leading;
  final List<Color> colors;

  const GradientButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.height = 48,
    this.borderRadius = 30,
    this.fontSize = 13,
    this.icon = Icons.arrow_forward,
    this.leading,
    this.colors = const [ColorsPath.primaryBlue, ColorsPath.aquaBlue],
  });

  /// Green variant for "complete / delivered" actions.
  const GradientButton.success({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.height = 48,
    this.borderRadius = 30,
    this.fontSize = 13,
    this.icon = Icons.check_circle_outline,
    this.leading,
  }) : colors = const [Color(0xFF059669), ColorsPath.statusGreen];

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !isLoading;
    final radius = BorderRadius.circular(borderRadius.r);

    return Opacity(
      opacity: onPressed == null && !isLoading ? 0.55 : 1.0,
      child: Pressable(enabled: enabled, child: Container(
        width: double.infinity,
        height: height.h,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors),
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.22),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: enabled ? onPressed : null,
            child: Center(
              child: isLoading
                  ? SizedBox(
                      height: 20.w,
                      width: 20.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: ColorsPath.white,
                      ),
                    )
                  : Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (leading != null) ...[
                            leading!,
                            SizedBox(width: 8.w),
                          ],
                          Flexible(
                            child: Text(
                              text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: fontSize.sp,
                                fontWeight: FontWeight.w800,
                                color: ColorsPath.white,
                              ),
                            ),
                          ),
                          if (icon != null) ...[
                            SizedBox(width: 8.w),
                            Icon(icon, size: 17.sp, color: ColorsPath.white),
                          ],
                        ],
                      ),
                    ),
            ),
          ),
        ),
      )),
    );
  }
}

/// White pill with blue border – secondary action next to [GradientButton].
class OutlinePillButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final Color color;
  final bool expand;

  const OutlinePillButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.height = 44,
    this.color = ColorsPath.primary,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final button = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        backgroundColor: ColorsPath.white,
        minimumSize: Size(0, height.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        side: BorderSide(color: color.withValues(alpha: 0.6), width: 1.3),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16.sp),
            SizedBox(width: 6.w),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
