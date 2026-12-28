
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

// ==========================================
// FOOTER ITEM MODEL
// ==========================================

class FooterItemData {
  final String text;
  final IconData? icon;

  final Color? textColor;
  final Color? iconColor;

  final double? fontSize;
  final double? iconSize;

  final FontWeight fontWeight;

  const FooterItemData({
    required this.text,
    this.icon,
    this.textColor,
    this.iconColor,
    this.fontSize,
    this.iconSize,
    this.fontWeight = FontWeight.w600,
  });
}

// ==========================================
// CUSTOM FOOTER WIDGET
// ==========================================

class CustomFooter extends StatelessWidget {
  final List<FooterItemData> items;

  // Compact mode
  final bool compact;

  // Separator customization
  final bool showSeparator;
  final Color? separatorColor;
  final double separatorSize;

  // Layout customization
  final double spacing;
  final double runSpacing;
  final WrapAlignment alignment;
  final WrapCrossAlignment crossAxisAlignment;

  // Default styling
  final Color? textColor;
  final Color? iconColor;
  final double? fontSize;
  final double? iconSize;
  final FontWeight fontWeight;

  const CustomFooter({
    super.key,
    required this.items,
    this.compact = false,

    this.showSeparator = true,
    this.separatorColor,
    this.separatorSize = 3,

    this.spacing = 7,
    this.runSpacing = 5,

    this.alignment = WrapAlignment.center,
    this.crossAxisAlignment = WrapCrossAlignment.center,

    this.textColor,
    this.iconColor,
    this.fontSize,
    this.iconSize,
    this.fontWeight = FontWeight.w600,
  });

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];

    for (int i = 0; i < items.length; i++) {
      final item = items[i];

      // Footer Item
      children.add(
        _buildItem(item),
      );

      // Separator
      if (showSeparator && i < items.length - 1) {
        children.add(
          _buildSeparator(),
        );
      }
    }

    return Wrap(
      alignment: alignment,
      crossAxisAlignment: crossAxisAlignment,
      spacing: spacing.w,
      runSpacing: runSpacing.h,
      children: children,
    );
  }

  // ==========================================
  // FOOTER ITEM
  // ==========================================

  Widget _buildItem(FooterItemData item) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (item.icon != null) ...[
          Icon(
            item.icon,
            size: item.iconSize ??
                iconSize ??
                (compact ? 11.sp : 13.sp),
            color: item.iconColor ??
                iconColor ??
                ColorsPath.verifiedBlue,
          ),

          SizedBox(width: 3.w),
        ],

        Text(
          item.text,
          style: TextStyle(
            fontSize: item.fontSize ??
                fontSize ??
                (compact ? 8.sp : 9.sp),
            color: item.textColor ??
                textColor ??
                ColorsPath.grey,
            fontWeight: item.fontWeight,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // SEPARATOR
  // ==========================================

  Widget _buildSeparator() {
    return Container(
      height: separatorSize.w,
      width: separatorSize.w,
      decoration: BoxDecoration(
        color: separatorColor ?? ColorsPath.lightBorder,
        shape: BoxShape.circle,
      ),
    );
  }
}
