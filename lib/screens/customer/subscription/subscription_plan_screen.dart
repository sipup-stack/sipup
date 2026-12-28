import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/choice_chips/choice_chips.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/quantity_stepper/quantity_stepper.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/subscription.dart';
import 'package:sipup_app/screens/customer/subscription/subscription_plan_controller.dart';
import 'package:sipup_app/screens/customer/widgets/supplier_card.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Water can subscription plan (Figma: Subscription Plan 20L / 5L).
class SubscriptionPlanScreen extends GetView<SubscriptionPlanController> {
  const SubscriptionPlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final ready = controller.state.value == ViewState.success;

      return AppScaffold(
        header: const AppHeader(
          title: 'Water Can Subscription',
          subtitle: 'Minimum 3 months · Delivered by local supplier',
        ),
        bottomBar: ready
            ? BottomActionBar(
                children: [
                  GradientButton(
                    text: 'Pay ${controller.total.rupee} & Subscribe',
                    onPressed: controller.subscribe,
                  ),
                  const FootnoteText(
                    'UPI & online payment only · No cash',
                    icon: Icons.verified_user_outlined,
                  ),
                ],
              )
            : null,
        children: ready
            ? _form()
            : [
                StateView(
                  state: controller.state.value,
                  onRetry: controller.load,
                  errorMessage: controller.errorMessage.value,
                  emptyTitle: 'No subscription suppliers nearby',
                  emptyMessage: 'We are onboarding 20L suppliers in your area.',
                  builder: (_) => const SizedBox.shrink(),
                ),
              ],
      );
    });
  }

  List<Widget> _form() {
    final type = controller.canType.value;
    final supplier = controller.selectedSupplier.value;
    final frequency = controller.frequency.value;
    final slot = controller.slotIndex.value;
    final months = controller.months.value;

    return [
      SegmentedTabs(
        options: CanType.values.map((t) => t.label).toList(),
        selectedIndex: type.index,
        onChanged: (i) => controller.canType.value = CanType.values[i],
      ),
      if (supplier != null)
        SupplierCard(
          supplier: supplier,
          selected: true,
          showPrice: false,
          actionText: 'Change',
          onAction: _chooseSupplier,
        ),
      AppCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    type == CanType.can20L ? 'Cans per delivery' : 'Jars per delivery',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: ColorsPath.textPrimary,
                    ),
                  ),
                  Text(
                    '${controller.pricePerUnit.rupee} per ${type.shortLabel}',
                    style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey),
                  ),
                ],
              ),
            ),
            QuantityStepper(
              value: controller.units.value,
              onIncrement: () => controller.changeUnits(1),
              onDecrement: () => controller.changeUnits(-1),
            ),
          ],
        ),
      ),
      const SectionTitle('Delivery frequency'),
      ChipGroup(
        options: DeliveryFrequency.values.map((f) => f.label).toList(),
        isSelected: (i) => DeliveryFrequency.values[i] == frequency,
        onTap: (i) => controller.frequency.value = DeliveryFrequency.values[i],
      ),
      const SectionTitle('Preferred time slot'),
      ChipGroup(
        options: SubscriptionPlanController.timeSlots,
        isSelected: (i) => i == slot,
        onTap: (i) => controller.slotIndex.value = i,
      ),
      const SectionTitle('Plan duration'),
      Row(
        children: [
          for (final duration in SubscriptionPlanController.durations) ...[
            Expanded(child: _durationCard(duration, duration == months, supplier, type)),
            if (duration != SubscriptionPlanController.durations.last) SizedBox(width: 8.w),
          ],
        ],
      ),
      InfoNote(
        '${type.depositPerUnit.rupee} × ${controller.units.value} = ${controller.deposit.rupee}, '
        'taken once with this order. Refunded when you return the '
        '${type == CanType.can20L ? 'cans' : 'jars'} at plan end.',
        title: 'Refundable deposit',
        tone: BadgeTone.warning,
        icon: Icons.shield_outlined,
      ),
      const InfoNote(
        'For regular home / office use. 1-day, wedding or event can orders '
        'are not available.',
      ),
      SummaryCard(
        title: 'Bill Summary',
        rows: [
          KeyValueRow(
            '${type.shortLabel}s (${controller.units.value} × ${controller.deliveries} deliveries)',
            '${controller.totalUnits}',
          ),
          KeyValueRow(
            'Price (${controller.totalUnits} × ${controller.pricePerUnit.rupee})',
            controller.waterAmount.rupee,
          ),
          KeyValueRow('Refundable deposit', controller.deposit.rupee),
          const KeyValueRow('Delivery fee', 'FREE', valueColor: ColorsPath.statusGreen),
        ],
        total: KeyValueRow('Total payable', controller.total.rupee, emphasize: true),
      ),
    ];
  }

  Widget _durationCard(int duration, bool selected, WaterSupplier? supplier, CanType type) {
    final saving = controller.savingPercent(duration);
    final price = supplier?.priceFor(type, duration) ?? 0;

    return AppCard(
      padding: EdgeInsets.all(10.w),
      color: selected ? ColorsPath.pillBackground : ColorsPath.white,
      borderColor: selected ? ColorsPath.primary : null,
      borderWidth: selected ? 1.5 : 1,
      shadow: false,
      onTap: () => controller.months.value = duration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? ColorsPath.primary : ColorsPath.hintText,
            size: 18.sp,
          ),
          SizedBox(height: 4.h),
          Text(
            '$duration Months',
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w800,
              color: ColorsPath.textPrimary,
            ),
          ),
          Text(
            '${price.rupee}/${type == CanType.can20L ? 'can' : 'jar'}',
            style: TextStyle(
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w700,
              color: ColorsPath.primary,
            ),
          ),
          SizedBox(height: 4.h),
          StatusBadge(
            duration == AppConstants.minSubscriptionMonths ? 'Minimum' : 'Save $saving%',
            tone: duration == AppConstants.minSubscriptionMonths
                ? BadgeTone.info
                : BadgeTone.success,
          ),
        ],
      ),
    );
  }

  void _chooseSupplier() {
    Get.bottomSheet<void>(
      Container(
        decoration: BoxDecoration(
          color: ColorsPath.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
        ),
        child: SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.all(16.w),
            children: [
              Text(
                'Choose a nearby supplier',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w800,
                  color: ColorsPath.textPrimary,
                ),
              ),
              SizedBox(height: 12.h),
              for (final supplier in controller.suppliers)
                Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: SupplierCard(
                    supplier: supplier,
                    selected: supplier.id == controller.selectedSupplier.value?.id,
                    actionText: 'Select',
                    onAction: () {
                      controller.selectedSupplier.value = supplier;
                      Get.back<void>();
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }
}
