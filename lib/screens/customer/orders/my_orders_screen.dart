import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/choice_chips/choice_chips.dart';
import 'package:sipup_app/common_components/notification_bell/notification_bell.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/screens/customer/orders/my_orders_controller.dart';
import 'package:sipup_app/screens/customer/widgets/order_card.dart';

/// My Orders tab: Active / Past, each with single and bulk orders.
class MyOrdersScreen extends GetView<MyOrdersController> {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final state = controller.state.value;
      final orders = controller.visible;

      return AppScaffold(
        header: const AppHeader(
          title: 'My Orders',
          subtitle: 'Order status, reorder & invoices',
          showBack: false,
          titleSize: 20,
          trailing: NotificationBell(),
        ),
        onRefresh: controller.load,
        children: [
          SegmentedTabs(
            options: [
              for (var i = 0; i < MyOrdersController.tabs.length; i++)
                '${MyOrdersController.tabs[i]}${controller.countFor(i) > 0 ? ' (${controller.countFor(i)})' : ''}',
            ],
            selectedIndex: controller.tabIndex.value,
            onChanged: (i) => controller.tabIndex.value = i,
          ),
          if (state != ViewState.success)
            StateView(
              state: state,
              onRetry: controller.load,
              errorMessage: controller.errorMessage.value,
              builder: (_) => const SizedBox.shrink(),
            )
          else if (orders.isEmpty)
            MessageView(
                art: Art.hero,
              icon: Icons.receipt_long_outlined,
              title: controller.emptyTitle,
              message: controller.tabIndex.value == 0 ? 'Your current orders and their status show here.' : 'Delivered and cancelled orders show here.',
              actionText: 'Order Water',
              onAction: () => Get.toNamed(Routes.catalog),
            )
          else
            for (final order in orders) OrderCard(order: order),
        ],
      );
    });
  }
}
