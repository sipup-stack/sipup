import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_list_tile/app_list_tile.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/notification_bell/notification_bell.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/subscription.dart';
import 'package:sipup_app/screens/customer/subscription/my_subscription_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// My Subscription tab (Figma: My Subscription).
class MySubscriptionScreen extends GetView<MySubscriptionController> {
  const MySubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final sub = controller.subscription;

      return AppScaffold(
        header: AppHeader(
          title: 'My Subscription',
          subtitle: sub == null ? 'Daily water, delivered' : '1 active plan',
          showBack: false,
          titleSize: 20,
          trailing: const NotificationBell(),
        ),
        children: sub == null ? _empty() : _active(sub),
      );
    });
  }

  List<Widget> _empty() {
    return [
      MessageView(
                art: Art.can,
        icon: Icons.autorenew,
        title: 'No active subscription',
        message:
            'Get 20L cans or 5L jars delivered on your schedule by a verified local supplier. '
            'Minimum 3 months.',
        actionText: 'Explore subscriptions',
        onAction: controller.startPlan,
      ),
      InfoNote(
        'Pick a nearby shop, choose cans, frequency and time slot, and pay online. The shop delivers your cans directly.',
        title: 'How it works',
      ),
    ];
  }

  List<Widget> _active(ActiveSubscription sub) {
    final next = sub.nextDelivery;

    return [
      _hero(sub),
      if (sub.isPaused)
        InfoNote(
          'Deliveries paused till ${DateLabels.short(sub.pausedUntil!)}.',
          tone: BadgeTone.warning,
          icon: Icons.pause_circle_outline,
        ),
      AppCard(
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  height: 40.w,
                  width: 40.w,
                  decoration: BoxDecoration(
                    color: ColorsPath.pillBackground,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Icon(Icons.local_shipping_outlined, color: ColorsPath.primary, size: 20.sp),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Next delivery · ${DateLabels.weekday(next)}',
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w800,
                          color: ColorsPath.textPrimary,
                        ),
                      ),
                      Text(
                        '${DateLabels.full(next)} · ${sub.timeSlot} · ${sub.units} ${sub.canType.shortLabel}s',
                        style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey),
                      ),
                      Text(
                        'Keep ${sub.units} empty ${sub.canType == CanType.can20L ? 'cans' : 'jars'} ready to return',
                        style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.warningText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: OutlinePillButton(
                    text: 'Skip delivery',
                    height: 38,
                    onPressed: controller.isBusy.value ? null : controller.skipNext,
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: OutlinePillButton(
                    text: 'Reschedule',
                    height: 38,
                    onPressed: controller.isBusy.value ? null : controller.reschedule,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SectionTitle('This week'),
      _weekStrip(sub),
      SummaryCard(
        title: 'Cans & Deposit',
        rows: [
          KeyValueRow('With you', '${sub.units} ${sub.canType.shortLabel}s'),
          KeyValueRow('Deposit held', '${sub.deposit.rupee} (refundable)'),
          KeyValueRow('Amount paid', '${sub.totalPaid.rupee} · UPI'),
        ],
      ),
      AppListGroup(
        children: [
          AppListTile(
            icon: sub.isPaused ? Icons.play_circle_outline : Icons.pause_circle_outline,
            title: sub.isPaused ? 'Resume subscription' : 'Pause subscription',
            subtitle: sub.isPaused ? 'Restart deliveries now' : 'Going out of town? Pause up to 7 days',
            onTap: controller.pauseOrResume,
          ),
          AppListTile(
            icon: Icons.edit_outlined,
            title: 'Change cans per delivery',
            subtitle: 'Applies from next delivery',
            onTap: controller.changeQuantity,
          ),
          AppListTile(
            icon: Icons.autorenew,
            title: 'Renew / extend plan',
            subtitle: 'Get 6 or 12 months at lower price',
            onTap: controller.changePlan,
          ),
          AppListTile(
            icon: Icons.help_outline,
            title: 'Raise an issue',
            subtitle: 'Late delivery, damaged can, refund',
            onTap: controller.raiseIssue,
          ),
        ],
      ),
    ];
  }

  Widget _hero(ActiveSubscription sub) {
    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ColorsPath.primaryBlue, ColorsPath.aquaBlue],
        ),
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(
                sub.isPaused ? 'PAUSED' : '● ACTIVE',
                tone: sub.isPaused ? BadgeTone.warning : BadgeTone.success,
              ),
              const Spacer(),
              Text(
                'Valid till ${DateLabels.short(sub.endDate)} ${sub.endDate.year}',
                style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.white),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              sub.canType == CanType.can20L
                  ? ArtImage(Art.can, height: 64.h)
                  : ArtImage(Art.bottles.first, height: 64.h),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${sub.canType.shortLabel} × ${sub.units}',
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w800,
                        color: ColorsPath.white,
                      ),
                    ),
                    Text(
                      '${sub.frequency.label} · ${sub.timeSlot}',
                      style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.white),
                    ),
                    Text(
                      sub.supplier.name,
                      style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(10.r),
            child: LinearProgressIndicator(
              value: sub.progress,
              minHeight: 6.h,
              color: ColorsPath.white,
              backgroundColor: ColorsPath.white.withValues(alpha: 0.3),
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            'Day ${sub.dayNumber} of ${sub.months * 30} · ${sub.totalDeliveries} deliveries in plan',
            style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.white),
          ),
        ],
      ),
    );
  }

  Widget _weekStrip(ActiveSubscription sub) {
    final days = controller.week;

    Color dotColor(DayStatus status) {
      switch (status) {
        case DayStatus.delivered:
          return ColorsPath.statusGreen;
        case DayStatus.upcoming:
          return ColorsPath.primary;
        case DayStatus.skipped:
          return ColorsPath.error;
        case DayStatus.today:
          return ColorsPath.white;
        case DayStatus.none:
          return ColorsPath.lightGrey;
      }
    }

    return Column(
      children: [
        Row(
          children: [
            for (final day in days)
              Expanded(
                child: Builder(
                  builder: (_) {
                    final status = controller.statusOf(sub, day);
                    final today = status == DayStatus.today;
                    return Container(
                      margin: EdgeInsets.symmetric(horizontal: 2.5.w),
                      padding: EdgeInsets.symmetric(vertical: 9.h),
                      decoration: BoxDecoration(
                        color: today ? ColorsPath.primary : ColorsPath.white,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: today ? ColorsPath.primary : ColorsPath.border,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            DateLabels.weekday(day),
                            style: TextStyle(
                              fontSize: 9.5.sp,
                              color: today ? ColorsPath.white : ColorsPath.grey,
                            ),
                          ),
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w800,
                              color: today ? ColorsPath.white : ColorsPath.textPrimary,
                            ),
                          ),
                          SizedBox(height: 3.h),
                          Container(
                            height: 6.w,
                            width: 6.w,
                            decoration: BoxDecoration(
                              color: dotColor(status),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
        SizedBox(height: 8.h),
        Wrap(
          spacing: 14.w,
          children: [
            _legend(ColorsPath.statusGreen, 'Delivered'),
            _legend(ColorsPath.primary, 'Upcoming'),
            _legend(ColorsPath.error, 'Skipped'),
          ],
        ),
      ],
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 6.w,
          width: 6.w,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 4.w),
        Text(label, style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey)),
      ],
    );
  }
}
