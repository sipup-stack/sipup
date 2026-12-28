import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/screens/partner/history/partner_history_controller.dart';
import 'package:sipup_app/screens/partner/widgets/partner_order_card.dart';

class PartnerHistoryScreen extends GetView<PartnerHistoryController> {
  const PartnerHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final state = controller.state.value;
      final orders = controller.orders.toList();
      return AppScaffold(
        onRefresh: controller.load,
        header: const AppHeader(title: 'Delivery history', showBack: false),
        spacing: 10,
        children: state != ViewState.success
            ? [
                StateView(
                  state: state,
                  onRetry: controller.load,
                  errorMessage: controller.errorMessage.value,
                  emptyTitle: 'No deliveries yet',
                  emptyMessage: 'Completed deliveries will show here.',
                  emptyIcon: Icons.history,
                  builder: (_) => const SizedBox.shrink(),
                ),
              ]
            : [
                for (final order in orders)
                  PartnerOrderCard(
                    order: order,
                    showStatus: true,
                    footer: order.deliveredAt == null
                        ? null
                        : Text('Delivered ${DateLabels.short(order.deliveredAt!)}, ${DateLabels.time(order.deliveredAt!)}'),
                  ),
              ],
      );
    });
  }
}
