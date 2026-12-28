import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:pinput/pinput.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/partner_models.dart';
import 'package:sipup_app/screens/partner/delivery/partner_delivery_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Active delivery (no map, no GPS): pickup → drop steps, call shop / customer,
/// call and the delivery code.
class PartnerDeliveryScreen extends GetView<PartnerDeliveryController> {
  const PartnerDeliveryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorsPath.background,
      body: Obx(() {
        final order = controller.order;
        if (order == null) {
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: Column(
                children: [
                  const AppHeader(title: 'Delivery'),
                  SizedBox(height: 40.h),
                  const InfoNote('No active delivery right now.', tone: BadgeTone.neutral),
                ],
              ),
            ),
          );
        }
        return SafeArea(
          child: Column(
            children: [
              AppHeader(
                title: 'Order #${order.id}',
                trailing: StatusBadge(order.status.label, tone: order.status.tone),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
                  children: [
                    Text(
                      controller.goingToCustomer ? 'Deliver to ${order.drop.name}' : 'Pick up from ${order.pickup?.name ?? 'shop'}',
                      style: TextStyle(fontSize: 19.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary),
                    ),
                    SizedBox(height: 12.h),
                    _stopCard(order),
                    SizedBox(height: 12.h),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(order.itemsLine, style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700)),
                          SizedBox(height: 4.h),
                          Text(
                            'You earn ${order.earning.rupee}',
                            style: TextStyle(fontSize: 11.sp, color: ColorsPath.statusGreen, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 14.h),
                    ..._action(order),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _stopCard(PartnerOrder order) {
    final toCustomer = controller.goingToCustomer;
    final stop = toCustomer ? order.drop : order.pickup;
    return AppCard(
      child: Row(
        children: [
          Icon(
            toCustomer ? Icons.location_on : Icons.storefront,
            color: toCustomer ? ColorsPath.error : ColorsPath.navySurface,
            size: 26.sp,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stop?.name ?? '', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800)),
                Text(stop?.address ?? '', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
                if (stop != null && stop.landmark.isNotEmpty)
                  Text('Landmark: ${stop.landmark}', style: TextStyle(fontSize: 10.5.sp, fontWeight: FontWeight.w700, color: ColorsPath.textSecondary)),
                if (toCustomer) ...[
                  SizedBox(height: 4.h),
                  Text('Call the customer if you cannot find the address.',
                      style: TextStyle(fontSize: 10.5.sp, fontWeight: FontWeight.w600, color: ColorsPath.warningText)),
                ],
              ],
            ),
          ),
          CircleIconButton(
            icon: Icons.call,
            iconColor: ColorsPath.statusGreen,
            tooltip: toCustomer ? 'Call customer' : 'Call shop',
            onTap: toCustomer ? controller.callCustomer : controller.callShop,
          ),
        ],
      ),
    );
  }

  List<Widget> _action(PartnerOrder order) {
    final busy = controller.isBusy.value;
    switch (order.status) {
      case PartnerOrderStatus.accepted:
        return const [
          InfoNote(
            'The shop is packing this order. You can pick it up once they mark it ready.',
            tone: BadgeTone.warning,
            icon: Icons.inventory_2_outlined,
          ),
        ];
      case PartnerOrderStatus.readyForPickup:
        return [
          GradientButton(
            text: 'Picked up from shop',
            icon: Icons.inventory_2_outlined,
            isLoading: busy,
            onPressed: busy ? null : controller.pickup,
          ),
        ];
      case PartnerOrderStatus.pickedUp:
        return [
          GradientButton(
            text: 'Start trip to customer',
            icon: Icons.navigation_outlined,
            isLoading: busy,
            onPressed: busy ? null : controller.startTrip,
          ),
          SizedBox(height: 14.h),
          ..._codeEntry(busy),
        ];
      case PartnerOrderStatus.onTheWay:
        return _codeEntry(busy);
      case PartnerOrderStatus.delivered:
      case PartnerOrderStatus.other:
        return const [];
    }
  }

  List<Widget> _codeEntry(bool busy) {
    final theme = PinTheme(
      width: 52.w,
      height: 52.w,
      textStyle: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary),
      decoration: BoxDecoration(
        color: ColorsPath.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: ColorsPath.border),
      ),
    );
    return [
      Text(
        'Ask the customer for the 4-digit delivery code',
        style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: ColorsPath.textPrimary),
      ),
      SizedBox(height: 10.h),
      Center(
        child: Pinput(
          length: 4,
          controller: controller.codeController,
          defaultPinTheme: theme,
          focusedPinTheme: theme.copyWith(
            decoration: theme.decoration!.copyWith(border: Border.all(color: ColorsPath.primary, width: 1.5)),
          ),
        ),
      ),
      SizedBox(height: 14.h),
      GradientButton.success(
        text: 'Mark delivered',
        isLoading: busy,
        onPressed: busy ? null : controller.deliver,
      ),
    ];
  }
}
