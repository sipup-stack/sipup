import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/role_bottom_nav/role_bottom_nav.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';
import 'package:sipup_app/screens/supplier/account/supplier_account_screen.dart';
import 'package:sipup_app/screens/supplier/dashboard/supplier_dashboard_screen.dart';
import 'package:sipup_app/screens/supplier/orders/supplier_orders_screen.dart';
import 'package:sipup_app/screens/supplier/products/supplier_products_screen.dart';
import 'package:sipup_app/screens/supplier/shell/supplier_shell_controller.dart';

/// Supplier app shell: Dashboard · Orders · Products · Account.
class SupplierShellScreen extends GetView<SupplierShellController> {
  const SupplierShellScreen({super.key});

  static const _items = [
    NavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard, label: 'Dashboard'),
    NavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long, label: 'Orders'),
    NavItem(icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2, label: 'Products'),
    NavItem(icon: Icons.person_outline, activeIcon: Icons.person, label: 'Account'),
  ];

  @override
  Widget build(BuildContext context) {
    final repo = SupplierRepository.to;

    return Obx(() {
      final newCount = repo.newOrders.length;
      final items = [
        _items[0],
        NavItem(
          icon: _items[1].icon,
          activeIcon: _items[1].activeIcon,
          label: newCount == 0 ? 'Orders' : 'Orders ($newCount)',
        ),
        _items[2],
        _items[3],
      ];

      return PopScope(
        // Back on a non-dashboard tab returns to Dashboard instead of closing the app.
        canPop: controller.currentIndex.value == SupplierShellController.dashboardTab,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.changeTab(SupplierShellController.dashboardTab);
        },
        child: Scaffold(
          body: IndexedStack(
            index: controller.currentIndex.value,
            children: [
              // Only the open tab runs its animations.
              TickerMode(enabled: controller.currentIndex.value == 0, child: const SupplierDashboardScreen()),
              TickerMode(enabled: controller.currentIndex.value == 1, child: const SupplierOrdersScreen()),
              TickerMode(enabled: controller.currentIndex.value == 2, child: const SupplierProductsScreen()),
              TickerMode(enabled: controller.currentIndex.value == 3, child: const SupplierAccountScreen()),
            ],
          ),
          bottomNavigationBar: RoleBottomNav(
            items: items,
            currentIndex: controller.currentIndex.value,
            onTap: controller.changeTab,
          ),
        ),
      );
    });
  }
}
