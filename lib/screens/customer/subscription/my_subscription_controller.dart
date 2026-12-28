import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/choice_chips/choice_chips.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/subscription.dart';
import 'package:sipup_app/data/repositories/subscription_repository.dart';
import 'package:sipup_app/screens/customer/subscription/subscription_plan_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

enum DayStatus { delivered, upcoming, skipped, today, none }

class MySubscriptionController extends GetxController {
  final _subscriptions = SubscriptionRepository.to;
  final isBusy = false.obs;

  ActiveSubscription? get subscription => _subscriptions.active.value;

  @override
  void onInit() {
    super.onInit();
    refreshSubscription();
  }

  Future<void> refreshSubscription() async {
    try {
      await _subscriptions.fetchActive();
    } on ApiException catch (_) {
      // Tab keeps the last known state; pull-to-refresh can retry.
    }
  }

  /// Monday → Sunday of the current week.
  List<DateTime> get week {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return List.generate(7, (i) => monday.add(Duration(days: i)));
  }

  DayStatus statusOf(ActiveSubscription sub, DateTime day) {
    final today = DateTime.now();
    final isToday = DateLabels.isSameDay(day, today);
    if (!sub.isDeliveryDay(day)) return isToday ? DayStatus.today : DayStatus.none;
    if (sub.isSkipped(day)) return DayStatus.skipped;
    if (isToday) return DayStatus.today;
    return day.isBefore(today) ? DayStatus.delivered : DayStatus.upcoming;
  }

  /// No subscription yet → list of 20L subscription shops in the locality / city.
  void startPlan() => Get.toNamed(Routes.exploreSubscriptions);

  void changePlan() => Get.toNamed(Routes.subscriptionPlan, arguments: subscription?.supplier);

  Future<void> skipNext() async {
    final sub = subscription;
    if (sub == null) return;
    final next = sub.nextDelivery;
    final ok = await AppDialogs.confirm(
      title: 'Skip delivery?',
      message: 'Skip the delivery on ${DateLabels.full(next)}? You will not be charged for it.',
      confirmText: 'Skip',
    );
    if (!ok) return;
    if (await _run(() => _subscriptions.skip(sub.subscriptionId, date: next))) {
      AppSnackbar.success('Delivery skipped', '${DateLabels.short(next)} delivery skipped.');
    }
  }

  Future<void> reschedule() async {
    final sub = subscription;
    if (sub == null) return;
    final slot = await _pick<String>(
      title: 'Choose a new time slot',
      options: SubscriptionPlanController.timeSlots,
      current: sub.timeSlot,
    );
    if (slot == null || slot == sub.timeSlot) return;
    if (await _run(() => _subscriptions.update(sub.subscriptionId, timeSlot: slot))) {
      AppSnackbar.success('Rescheduled', 'Deliveries will now come at $slot.');
    }
  }

  Future<void> pauseOrResume() async {
    final sub = subscription;
    if (sub == null) return;

    if (sub.isPaused) {
      if (await _run(() => _subscriptions.resume(sub.subscriptionId))) {
        AppSnackbar.success('Resumed', 'Deliveries will continue from the next slot.');
      }
      return;
    }

    final days = await _pick<int>(
      title: 'Pause deliveries for',
      options: const [2, 3, 5, 7],
      labelOf: (d) => '$d days',
    );
    if (days == null) return;
    if (await _run(() => _subscriptions.pause(sub.subscriptionId, days: days))) {
      final until = subscription?.pausedUntil ?? DateTime.now().add(Duration(days: days));
      AppSnackbar.success('Paused', 'No deliveries till ${DateLabels.short(until)}.');
    }
  }

  Future<void> changeQuantity() async {
    final sub = subscription;
    if (sub == null) return;
    final units = await _pick<int>(
      title: '${sub.canType.shortLabel}s per delivery',
      options: const [1, 2, 3, 4, 5, 6],
      current: sub.units,
      labelOf: (u) => '$u',
    );
    if (units == null || units == sub.units) return;
    // Extra deposit / refund difference is settled by admin for now.
    if (await _run(() => _subscriptions.update(sub.subscriptionId, units: units))) {
      AppSnackbar.success('Updated', '$units ${sub.canType.shortLabel}s from next delivery.');
    }
  }

  /// Late delivery, damaged can or refund → Help & support (query form).
  void raiseIssue() => Get.toNamed(Routes.helpSupport, arguments: 'Subscription ${subscription?.id ?? ''}'.trim());

  /// Runs a subscription API call; returns true when it worked.
  Future<bool> _run(Future<ActiveSubscription> Function() request) async {
    if (isBusy.value) return false;
    isBusy.value = true;
    try {
      await request();
      return true;
    } on ApiException catch (e) {
      AppSnackbar.error('Could not update', e.message);
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  /// Small reusable chip picker bottom sheet.
  Future<T?> _pick<T>({
    required String title,
    required List<T> options,
    T? current,
    String Function(T)? labelOf,
  }) {
    return Get.bottomSheet<T>(
      Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 28.h),
        decoration: BoxDecoration(
          color: ColorsPath.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w800,
                color: ColorsPath.textPrimary,
              ),
            ),
            SizedBox(height: 14.h),
            ChipGroup(
              options: options.map((o) => labelOf?.call(o) ?? '$o').toList(),
              isSelected: (i) => options[i] == current,
              onTap: (i) => Get.back(result: options[i]),
            ),
          ],
        ),
      ),
    );
  }
}
