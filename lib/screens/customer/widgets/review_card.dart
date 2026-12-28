import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/catalog_models.dart';
import 'package:sipup_app/screens/customer/widgets/product_tile.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// One customer review: name, stars, comment and tags.
class ReviewCard extends StatelessWidget {
  final ShopReview review;
  final String? orderNo;

  const ReviewCard({super.key, required this.review, this.orderNo});

  @override
  Widget build(BuildContext context) {
    final r = review;
    final line = [if (orderNo != null) '#$orderNo', if (r.at != null) DateLabels.short(r.at!)].join(' · ');
    return AppCard(
      padding: EdgeInsets.all(12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(r.name, style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w700, color: ColorsPath.textPrimary))),
            RatingChip(rating: r.stars.toDouble(), dense: true),
          ]),
          if (line.isNotEmpty) Text(line, style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey)),
          if (r.comment.isNotEmpty) ...[
            SizedBox(height: 4.h),
            Text(r.comment, style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.textSecondary, height: 1.4)),
          ],
          if (r.tags.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Wrap(spacing: 6.w, runSpacing: 6.h, children: [for (final t in r.tags) StatusBadge(t, tone: BadgeTone.neutral)]),
          ],
        ],
      ),
    );
  }
}
