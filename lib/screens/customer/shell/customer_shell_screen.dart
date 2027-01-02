import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/role_bottom_nav/role_bottom_nav.dart';
import 'package:sipup_app/screens/customer/account/customer_account_screen.dart';
import 'package:sipup_app/screens/customer/home/customer_home_screen.dart';
import 'package:sipup_app/screens/customer/orders/my_orders_screen.dart';
import 'package:sipup_app/screens/customer/shell/customer_shell_controller.dart';
import 'package:sipup_app/screens/customer/subscription/my_subscription_screen.dart';

/// Customer app shell: Home · Orders · Subscription · Account.
class CustomerShellScreen extends GetView<CustomerShellController> {
  const CustomerShellScreen({super.key});

  static const _items = [
    NavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
    NavItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
      label: 'Orders',
    ),
    NavItem(
      icon: Icons.autorenew_outlined,
      activeIcon: Icons.autorenew,
      label: 'Subscription',
    ),
    NavItem(icon: Icons.person_outline, activeIcon: Icons.person, label: 'Account'),
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => PopScope(
        // Back on a non-home tab returns to Home instead of closing the app.
        canPop: controller.currentIndex.value == CustomerShellController.homeTab,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.changeTab(CustomerShellController.homeTab);
        },
        child: Scaffold(
          body: IndexedStack(
            index: controller.currentIndex.value,
            children: [
              // Only the open tab runs its animations.
              TickerMode(enabled: controller.currentIndex.value == 0, child: const CustomerHomeScreen()),
              TickerMode(enabled: controller.currentIndex.value == 1, child: const MyOrdersScreen()),
              TickerMode(enabled: controller.currentIndex.value == 2, child: const MySubscriptionScreen()),
              TickerMode(enabled: controller.currentIndex.value == 3, child: const CustomerAccountScreen()),
            ],
          ),
          bottomNavigationBar: RoleBottomNav(
            items: _items,
            currentIndex: controller.currentIndex.value,
            onTap: controller.changeTab,
          ),
        ),
      ),
    );
  }
}
