import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/rating_summary.dart';
import 'package:sipup_app/data/models/user_role.dart';
import 'package:sipup_app/data/repositories/partner_repository.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';
import 'package:sipup_app/screens/customer/widgets/review_card.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Supplier and delivery partner: average rating, star breakdown and reviews.
class MyRatingsController extends GetxController {
  final state = ViewState.loading.obs;
  final error = ''.obs;
  final summary = const RatingSummary().obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    try {
      summary.value = SessionService.to.role.value == UserRole.supplier
          ? await SupplierRepository.to.myRatings()
          : await PartnerRepository.to.myRatings();
      state.value = ViewState.success;
    } on ApiException catch (e) {
      error.value = e.message;
      state.value = ViewState.error;
    }
  }
}

class MyRatingsScreen extends GetView<MyRatingsController> {
  const MyRatingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final state = controller.state.value;
      final s = controller.summary.value;
      return AppScaffold(
        header: const AppHeader(title: 'Ratings & reviews', subtitle: 'What customers said after delivery'),
        onRefresh: controller.load,
        children: [
          if (state != ViewState.success)
            StateView(state: state, onRetry: controller.load, errorMessage: controller.error.value, builder: (_) => const SizedBox.shrink())
          else if (s.ratingCount == 0)
            const MessageView(
              icon: Icons.star_outline_rounded,
              title: 'No ratings yet',
              message: 'Customers can rate you after each delivered order.',
            )
          else ...[
            _summary(s),
            for (final r in s.reviews) ReviewCard(review: r.review, orderNo: r.orderNo),
          ],
        ],
      );
    });
  }

  Widget _summary(RatingSummary s) {
    return AppCard(
      child: Row(
        children: [
          Column(
            children: [
              Text(s.rating.toStringAsFixed(1), style: TextStyle(fontSize: 34.sp, fontWeight: FontWeight.w900, color: ColorsPath.textPrimary)),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    Icon(i <= s.rating.round() ? Icons.star_rounded : Icons.star_outline_rounded, size: 15.sp, color: ColorsPath.warning),
                ],
              ),
              SizedBox(height: 2.h),
              Text('${s.ratingCount} rating${s.ratingCount == 1 ? '' : 's'}', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
            ],
          ),
          SizedBox(width: 20.w),
          Expanded(
            child: Column(
              children: [
                for (var star = 5; star >= 1; star--)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 2.h),
                    child: Row(
                      children: [
                        SizedBox(width: 22.w, child: Text('$star★', style: TextStyle(fontSize: 10.sp, color: ColorsPath.textSecondary))),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6.r),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: s.reviews.isEmpty ? 0 : s.countOf(star) / s.reviews.length),
                              duration: const Duration(milliseconds: 600),
                              curve: Curves.easeOutCubic,
                              builder: (_, value, _) => LinearProgressIndicator(
                                value: value,
                                minHeight: 7.h,
                                backgroundColor: ColorsPath.lightBorder,
                                color: star >= 4 ? ColorsPath.statusGreen : star == 3 ? ColorsPath.warning : ColorsPath.error,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 24.w, child: Text('${s.countOf(star)}', textAlign: TextAlign.right, style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
