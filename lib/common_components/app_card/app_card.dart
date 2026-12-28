import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/motion/motion.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// White rounded card with the soft blue shadow used across SipUp screens.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color color;
  final Color? borderColor;
  final double borderWidth;
  final bool shadow;
  final VoidCallback? onTap;
  final Gradient? gradient;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = 20,
    this.color = ColorsPath.cardBackground,
    this.borderColor,
    this.borderWidth = 1,
    this.shadow = true,
    this.onTap,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius.r);

    final content = Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: borderRadius,
        border: Border.all(
          color: borderColor ?? ColorsPath.border.withValues(alpha: 0.5),
          width: borderWidth,
        ),
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: ColorsPath.primary.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: child,
    );

    if (onTap == null) return content;

    return Pressable(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(onTap: onTap, borderRadius: borderRadius, child: content),
      ),
    );
  }
}
