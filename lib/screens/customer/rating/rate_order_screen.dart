import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/choice_chips/choice_chips.dart';
import 'package:sipup_app/common_components/custom_textfield/custom_textfield.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/screens/customer/rating/rate_order_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Delivered & rating (Figma: Delivered & Rating).
class RateOrderScreen extends GetView<RateOrderController> {
  const RateOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final order = controller.order;

    return AppScaffold(
      padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 24.h),
      bottomBar: BottomActionBar(
        children: [
          Obx(
            () => GradientButton(
              text: 'Submit Rating',
              icon: null,
              isLoading: controller.isSubmitting.value,
              onPressed: controller.canSubmit ? controller.submit : null,
            ),
          ),
          TextButton(onPressed: controller.skip, child: const Text('Skip')),
        ],
      ),
      children: [
        Column(
          children: [
            Container(
              height: 72.w,
              width: 72.w,
              decoration: const BoxDecoration(
                color: ColorsPath.statusGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check_rounded, color: ColorsPath.white, size: 40.sp),
            ),
            SizedBox(height: 12.h),
            Text(
              'Delivered!',
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.w800,
                color: ColorsPath.textPrimary,
              ),
            ),
            Text(
              'Your water has been delivered',
              style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.grey),
            ),
          ],
        ),
        AppCard(
          padding: EdgeInsets.all(12.w),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  order.itemsSummary,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: ColorsPath.textPrimary,
                  ),
                ),
              ),
              const StatusBadge('Paid online', tone: BadgeTone.success),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ratingRow('DELIVERY PARTNER', order.riderName ?? 'Delivery partner', controller.riderRating),
              const Divider(height: 24),
              _ratingRow('WATER SUPPLIER', order.supplierName, controller.supplierRating),
            ],
          ),
        ),
        Text(
          'How was it? (optional)',
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w700,
            color: ColorsPath.textPrimary,
          ),
        ),
        Obx(() {
          // Read the observable inside the builder so Obx tracks it.
          final selected = controller.selectedTags.toSet();
          return ChipGroup(
            options: RateOrderController.feedbackTags,
            isSelected: selected.contains,
            onTap: controller.toggleTag,
          );
        }),
        CustomTextField(
          controller: controller.commentController,
          hintText: 'Add a comment (optional)',
          maxLine: 3,
          minLine: 2,
          borderRadius: 14,
        ),
        Center(
          child: TextButton(
            onPressed: controller.reportProblem,
            child: const Text('Report a problem'),
          ),
        ),
      ],
    );
  }

  Widget _ratingRow(String caption, String name, RxInt rating) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          caption,
          style: TextStyle(
            fontSize: 9.5.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            color: ColorsPath.grey,
          ),
        ),
        Text(
          name,
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w800,
            color: ColorsPath.textPrimary,
          ),
        ),
        SizedBox(height: 4.h),
        Obx(
          () => Row(
            children: [
              for (var star = 1; star <= 5; star++)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => rating.value = star,
                  icon: Icon(
                    star <= rating.value ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: star <= rating.value ? ColorsPath.warning : ColorsPath.hintText,
                    size: 30.sp,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
