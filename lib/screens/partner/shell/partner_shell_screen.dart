import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/role_bottom_nav/role_bottom_nav.dart';
import 'package:sipup_app/screens/partner/account/partner_account_screen.dart';
import 'package:sipup_app/screens/partner/earnings/partner_earnings_screen.dart';
import 'package:sipup_app/screens/partner/history/partner_history_screen.dart';
import 'package:sipup_app/screens/partner/home/partner_home_screen.dart';
import 'package:sipup_app/screens/partner/shell/partner_shell_controller.dart';

/// Delivery Partner app shell: Home · Earnings · History · Account.
class PartnerShellScreen extends GetView<PartnerShellController> {
  const PartnerShellScreen({super.key});

  static const _items = [
    NavItem(icon: Icons.delivery_dining_outlined, activeIcon: Icons.delivery_dining, label: 'Home'),
    NavItem(icon: Icons.account_balance_wallet_outlined, activeIcon: Icons.account_balance_wallet, label: 'Earnings'),
    NavItem(icon: Icons.history_outlined, activeIcon: Icons.history, label: 'History'),
    NavItem(icon: Icons.person_outline, activeIcon: Icons.person, label: 'Account'),
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final index = controller.currentIndex.value;
      return PopScope(
        // Back on another tab returns Home instead of closing the app.
        canPop: index == PartnerShellController.homeTab,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.changeTab(PartnerShellController.homeTab);
        },
        child: Scaffold(
          body: IndexedStack(
            index: index,
            children: const [
              PartnerHomeScreen(),
              PartnerEarningsScreen(),
              PartnerHistoryScreen(),
              PartnerAccountScreen(),
            ],
          ),
          bottomNavigationBar: RoleBottomNav(
            items: _items,
            currentIndex: index,
            onTap: controller.changeTab,
          ),
        ),
      );
    });
  }
}
