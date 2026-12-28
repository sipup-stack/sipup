import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/expandable_text/expandable_text.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/subscription.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Nearby 20L supplier card ("Subscribe" on Home, "Change" on the plan).
class SupplierCard extends StatelessWidget {
  final WaterSupplier supplier;
  final String actionText;
  final VoidCallback? onAction;
  final bool selected;
  final bool showPrice;

  const SupplierCard({
    super.key,
    required this.supplier,
    this.actionText = 'Subscribe',
    this.onAction,
    this.selected = false,
    this.showPrice = true,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.all(12.w),
      borderColor: selected ? ColorsPath.primary : null,
      borderWidth: selected ? 1.5 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 56.w,
                width: 56.w,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [ColorsPath.waveBack, ColorsPath.waveFront],
                  ),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Icon(Icons.storefront_outlined, color: ColorsPath.primary, size: 26.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      supplier.name,
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w800,
                        color: ColorsPath.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Row(
                      children: [
                        Icon(Icons.star_rounded, size: 14.sp, color: ColorsPath.warning),
                        Text(
                          ' ${supplier.rating} (${supplier.reviews})',
                          style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.textSecondary),
                        ),
                        SizedBox(width: 6.w),
                        Icon(Icons.location_on_outlined, size: 13.sp, color: ColorsPath.grey),
                        Flexible(
                          child: ExpandableText(
                            [supplier.distanceLabel, supplier.area].where((s) => s.isNotEmpty).join(' · '),
                            style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 4.h,
                      children: [
                        for (final tag in supplier.tags) StatusBadge(tag),
                        if (supplier.isVerified)
                          const StatusBadge('Verified', tone: BadgeTone.success, icon: Icons.verified),
                        if (supplier.isNew) const StatusBadge('New', tone: BadgeTone.warning),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (showPrice || onAction != null) ...[
            SizedBox(height: 10.h),
            const Divider(),
            SizedBox(height: 8.h),
            Row(
              children: [
                if (showPrice)
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey),
                        children: [
                          const TextSpan(text: 'From '),
                          TextSpan(
                            text: supplier.priceFor(CanType.can20L, 12).rupee,
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w800,
                              color: ColorsPath.textPrimary,
                            ),
                          ),
                          const TextSpan(text: ' per can'),
                        ],
                      ),
                    ),
                  )
                else
                  const Spacer(),
                if (onAction != null)
                  SizedBox(
                    height: 34.h,
                    child: ElevatedButton(
                      onPressed: onAction,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorsPath.primary,
                        foregroundColor: ColorsPath.white,
                        elevation: 0,
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        actionText,
                        style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
