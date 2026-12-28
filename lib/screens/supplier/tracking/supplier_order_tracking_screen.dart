import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/order_timeline/order_timeline.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/screens/supplier/tracking/supplier_order_tracking_controller.dart';

/// Supplier: order status timeline, customer and delivery partner (no map).
class SupplierOrderTrackingScreen extends GetView<SupplierOrderTrackingController> {
  const SupplierOrderTrackingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final order = controller.order;
    return Obx(() {
      final state = controller.state.value;
      final tracking = controller.tracking.value;

      return AppScaffold(
        header: AppHeader(title: 'Order #${order.id}'),
        onRefresh: controller.load,
        spacing: 12,
        children: [
          if (state != ViewState.success)
            StateView(
              state: state,
              onRetry: controller.load,
              errorMessage: controller.errorMessage.value,
              builder: (_) => const SizedBox.shrink(),
            )
          else ...[
            AppCard(child: OrderTimeline(steps: controller.timeline)),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusBadge(controller.statusLabel, tone: BadgeTone.info, icon: Icons.delivery_dining),
                  SizedBox(height: 10.h),
                  KeyValueRow('Customer', order.customerName),
                  KeyValueRow('Address', order.address.isEmpty ? order.area : order.address),
                  KeyValueRow('Items', order.itemsLine),
                  KeyValueRow('Your amount', order.amount.rupee),
                  if (tracking?.partnerName != null)
                    KeyValueRow('Delivery partner', controller.partnerLine),
                ],
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: controller.callCustomer,
                    icon: const Icon(Icons.call_outlined),
                    label: const Text('Call customer'),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: tracking?.partnerMobile == null ? null : controller.callPartner,
                    icon: const Icon(Icons.delivery_dining_outlined),
                    label: const Text('Call partner'),
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    });
  }
}
