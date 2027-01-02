import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// "Item total ......... ₹40" row for bills and detail cards.
class KeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasize;

  const KeyValueRow(
    this.label,
    this.value, {
    super.key,
    this.valueColor,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    // Width split label : value, by how long the value is.
    final (labelFlex, valueFlex) = value.length <= 7 ? (3, 1) : value.length <= 14 ? (1, 1) : (2, 3);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: labelFlex,
            child: Text(
              label,
              style: TextStyle(
                fontSize: emphasize ? 13.sp : 11.5.sp,
                color: emphasize ? ColorsPath.textPrimary : ColorsPath.grey,
                fontWeight: emphasize ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          SizedBox(width: 10.w),
          // Expanded: stays on the right edge; a long value wraps instead of overflowing.
          Expanded(flex: valueFlex, child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: emphasize ? 14.sp : 11.5.sp,
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
              color: valueColor ?? ColorsPath.textPrimary,
            ),
          )),
        ],
      ),
    );
  }
}

/// A bill / summary card: title + rows + divider + total.
class SummaryCard extends StatelessWidget {
  final String title;
  final List<KeyValueRow> rows;
  final KeyValueRow? total;
  final Widget? footer;

  const SummaryCard({
    super.key,
    required this.title,
    required this.rows,
    this.total,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w800,
              color: ColorsPath.textPrimary,
            ),
          ),
          SizedBox(height: 6.h),
          ...rows,
          if (total != null) ...[
            Padding(
              padding: EdgeInsets.symmetric(vertical: 6.h),
              child: const Divider(),
            ),
            total!,
          ],
          if (footer != null) ...[SizedBox(height: 8.h), footer!],
        ],
      ),
    );
  }
}
