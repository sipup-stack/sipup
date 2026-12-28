import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/screens/partner/earnings/partner_earnings_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

class PartnerEarningsScreen extends GetView<PartnerEarningsController> {
  const PartnerEarningsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final state = controller.state.value;
      final e = controller.earnings.value;
      return AppScaffold(
        onRefresh: controller.load,
        header: const AppHeader(title: 'Earnings', showBack: false),
        spacing: 12,
        children: state != ViewState.success
            ? [
                StateView(
                  state: state,
                  onRetry: controller.load,
                  errorMessage: controller.errorMessage.value,
                  builder: (_) => const SizedBox.shrink(),
                ),
              ]
            : [
                AppCard(
                  gradient: const LinearGradient(colors: [ColorsPath.primaryBlue, ColorsPath.aquaBlue]),
                  borderColor: Colors.transparent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('This week', style: TextStyle(fontSize: 11.sp, color: ColorsPath.navyMutedText)),
                      SizedBox(height: 4.h),
                      Text(
                        e.thisWeek.amount.rupee,
                        style: TextStyle(fontSize: 26.sp, fontWeight: FontWeight.w800, color: ColorsPath.white),
                      ),
                      Text(
                        '${e.thisWeek.deliveries} deliveries since Monday',
                        style: TextStyle(fontSize: 11.sp, color: ColorsPath.white),
                      ),
                    ],
                  ),
                ),
                AppCard(
                  child: Column(
                    children: [
                      KeyValueRow('Today', '${e.today.amount.rupee} · ${e.today.deliveries} deliveries'),
                      KeyValueRow('This week', '${e.thisWeek.amount.rupee} · ${e.thisWeek.deliveries} deliveries'),
                      KeyValueRow('All time', '${e.allTime.amount.rupee} · ${e.allTime.deliveries} deliveries',
                          emphasize: true),
                    ],
                  ),
                ),
                const InfoNote(
                  'Earnings are paid weekly to your bank / UPI by SipUp.',
                  tone: BadgeTone.info,
                  icon: Icons.account_balance_outlined,
                ),
              ],
      );
    });
  }
}
