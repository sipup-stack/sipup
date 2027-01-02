import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/choice_chips/choice_chips.dart';
import 'package:sipup_app/common_components/notification_bell/notification_bell.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/screens/supplier/orders/supplier_orders_controller.dart';
import 'package:sipup_app/screens/supplier/widgets/supplier_order_card.dart';

/// Supplier Orders tab: New / In progress / Completed + type filter.
class SupplierOrdersScreen extends GetView<SupplierOrdersController> {
  const SupplierOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final tab = controller.tabIndex.value;
      final kind = controller.kindIndex.value;
      final orders = controller.visible;
      final tabLabels = [
        for (var i = 0; i < SupplierOrdersController.tabs.length; i++)
          '${SupplierOrdersController.tabs[i]} (${controller.countFor(i)})',
      ];

      return AppScaffold(
        onRefresh: controller.refreshData,
        header: const AppHeader(
          title: 'Orders',
          subtitle: 'Retail, 20L subscription & bulk',
          showBack: false,
          titleSize: 20,
          trailing: NotificationBell(),
        ),
        children: [
          SegmentedTabs(
            options: tabLabels,
            selectedIndex: tab,
            onChanged: (i) => controller.tabIndex.value = i,
          ),
          ChipGroup(
            options: SupplierOrdersController.kindFilters,
            isSelected: (i) => i == kind,
            onTap: (i) => controller.kindIndex.value = i,
            scrollable: true,
          ),
          if (orders.isEmpty)
            MessageView(
                art: Art.shop,
              icon: Icons.receipt_long_outlined,
              title: controller.emptyTitle,
              message: 'Orders from customers within 1–2 km of your shop appear here.',
            )
          else
            for (final order in orders) SupplierOrderCard(key: ValueKey(order.id), order: order),
        ],
      );
    });
  }
}
