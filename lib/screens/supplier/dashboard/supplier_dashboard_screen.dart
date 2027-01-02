import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/banner_carousel/banner_carousel.dart';
import 'package:sipup_app/common_components/notification_bell/notification_bell.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/supplier_profile.dart';
import 'package:sipup_app/screens/supplier/dashboard/supplier_dashboard_controller.dart';
import 'package:sipup_app/screens/supplier/shell/supplier_shell_controller.dart';
import 'package:sipup_app/screens/supplier/widgets/supplier_order_card.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Supplier dashboard: shop open/close, inventory / orders / subscriber
/// numbers, today's new orders, banners and quick actions.
class SupplierDashboardScreen extends GetView<SupplierDashboardController> {
  const SupplierDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = controller.repo;
    return Obx(() {
      final d = repo.dashboard.value;
      return AppScaffold(
        header: _appBar(d),
        onRefresh: controller.refreshData,
        children: controller.state.value != ViewState.success || d == null
            ? [
                StateView(
                  state: controller.state.value == ViewState.success ? ViewState.loading : controller.state.value,
                  onRetry: controller.load,
                  errorMessage: controller.errorMessage.value,
                  builder: (_) => const SizedBox.shrink(),
                ),
              ]
            : [
                _shopToggle(),
                _todayCard(d),
                _statsGrid(d),
                SectionTitle(
                  "Today's new orders",
                  subtitle: repo.newOrders.isEmpty ? 'Orders confirmed by SipUp appear here to pack' : '${repo.newOrders.length} to pack',
                  actionText: 'All orders',
                  onAction: () => Get.find<SupplierShellController>().changeTab(SupplierShellController.ordersTab),
                ),
                if (repo.newOrders.isEmpty)
                  const MessageView(
                art: Art.shop,
                    icon: Icons.inbox_outlined,
                    title: 'No new orders right now',
                    message: 'New orders appear here instantly with a notification.',
                  )
                else
                  for (final o in repo.newOrders.take(5)) SupplierOrderCard(order: o),
                if (d.banners.isNotEmpty) BannerCarousel(banners: d.banners, onTap: controller.openBanner, height: 118),
                const SectionTitle('Quick actions'),
                Row(
                  children: [
                    Expanded(child: _action(Icons.add_box_outlined, 'Add product', controller.addProduct)),
                    SizedBox(width: 10.w),
                    Expanded(child: _action(Icons.inventory_outlined, 'Stock update', controller.openStock)),
                    SizedBox(width: 10.w),
                    Expanded(child: _action(Icons.account_balance_wallet_outlined, 'Payouts', controller.openPayouts)),
                  ],
                ),
                _reportCard(d),
              ],
      );
    });
  }

  Widget _appBar(SupplierDashboard? d) {
    final repo = controller.repo;
    return Container(
      color: ColorsPath.white,
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 10.h),
      child: Row(
        children: [
          Container(
            width: 42.w,
            height: 42.w,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [ColorsPath.primaryBlue, ColorsPath.aquaBlue]),
              borderRadius: BorderRadius.circular(12.r),
            ),
            alignment: Alignment.center,
            child: Text(
              repo.shopName.value.isEmpty ? 'S' : repo.shopName.value.trim()[0].toUpperCase(),
              style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800, color: ColorsPath.white),
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(repo.shopName.value.isEmpty ? 'My shop' : repo.shopName.value,
                    style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                if ((d?.ownerName ?? repo.ownerName.value).isNotEmpty)
                  Text(d?.ownerName ?? repo.ownerName.value, style: TextStyle(fontSize: 11.sp, color: ColorsPath.textSecondary, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 12.sp, color: ColorsPath.primary),
                    SizedBox(width: 2.w),
                    Expanded(
                      child: Text(repo.shopArea.isEmpty ? 'Shop location' : repo.shopArea,
                          style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const NotificationBell(),
        ],
      ),
    );
  }

  Widget _shopToggle() {
    final open = controller.repo.isShopOpen.value;
    return AppCard(
      color: open ? ColorsPath.statusGreenBackground : ColorsPath.errorBackground,
      borderColor: open ? ColorsPath.statusGreen.withValues(alpha: 0.4) : ColorsPath.error.withValues(alpha: 0.4),
      shadow: false,
      padding: EdgeInsets.fromLTRB(14.w, 8.h, 8.w, 8.h),
      child: Row(
        children: [
          Icon(open ? Icons.storefront : Icons.store_mall_directory_outlined, color: open ? ColorsPath.statusGreen : ColorsPath.error, size: 26.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(open ? 'Shop is OPEN' : 'Shop is CLOSED',
                    style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: open ? ColorsPath.statusGreen : ColorsPath.error)),
                Text(open ? 'Customers nearby can order from you' : 'Customers see "Shop closed" and cannot order',
                    style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.textSecondary)),
              ],
            ),
          ),
          Switch.adaptive(value: open, activeTrackColor: ColorsPath.statusGreen, onChanged: controller.toggleShop),
        ],
      ),
    );
  }

  Widget _todayCard(SupplierDashboard d) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22.r),
      child: WaterBackdrop(
      waves: false,
      child: Padding(padding: EdgeInsets.all(16.w), child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("TODAY'S EARNINGS", style: TextStyle(fontSize: 10.sp, letterSpacing: 0.6, fontWeight: FontWeight.w800, color: ColorsPath.white.withValues(alpha: 0.85))),
                Text(d.todayEarnings.rupee, style: TextStyle(fontSize: 26.sp, fontWeight: FontWeight.w900, color: ColorsPath.white)),
                Text('${d.todayOrders} orders · ${d.todayDelivered} delivered', style: TextStyle(fontSize: 11.sp, color: ColorsPath.white)),
              ],
            ),
          ),
          Container(width: 1, height: 52.h, color: ColorsPath.white.withValues(alpha: 0.3)),
          SizedBox(width: 14.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('THIS MONTH', style: TextStyle(fontSize: 10.sp, letterSpacing: 0.6, fontWeight: FontWeight.w800, color: ColorsPath.white.withValues(alpha: 0.85))),
              Text(d.monthEarnings.rupee, style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
              Text('${d.monthOrders} delivered', style: TextStyle(fontSize: 11.sp, color: ColorsPath.white)),
            ],
          ),
        ],
      ))),
    );
  }

  Widget _statsGrid(SupplierDashboard d) {
    final tiles = <({IconData icon, String label, String value, Color color, VoidCallback? onTap})>[
      (icon: Icons.fiber_new_outlined, label: 'New orders', value: '${controller.repo.newOrders.length}', color: ColorsPath.primary,
          onTap: () => Get.find<SupplierShellController>().changeTab(SupplierShellController.ordersTab)),
      (icon: Icons.local_shipping_outlined, label: 'In progress', value: '${d.inProgress}', color: ColorsPath.violet,
          onTap: () => Get.find<SupplierShellController>().changeTab(SupplierShellController.ordersTab)),
      (icon: Icons.groups_outlined, label: '20L subscribers', value: '${d.activeSubscribers}', color: ColorsPath.statusGreen, onTap: null),
      (icon: Icons.propane_tank_outlined, label: "Today's cans", value: '${d.todaySubscriptionCans}', color: ColorsPath.aquaBlue, onTap: null),
      (icon: Icons.inventory_2_outlined, label: 'Products live', value: '${d.productsLive}/${d.productsTotal}', color: ColorsPath.primary, onTap: controller.openStock),
      (icon: Icons.warning_amber_rounded, label: 'Low stock', value: '${d.lowStockItems}', color: ColorsPath.warning, onTap: controller.openStock),
      (icon: Icons.remove_shopping_cart_outlined, label: 'Out of stock', value: '${d.outOfStockItems}', color: ColorsPath.error, onTap: controller.openStock),
      (icon: Icons.all_inbox_outlined, label: 'Units in stock', value: '${d.stockUnits}', color: ColorsPath.navySurface, onTap: controller.openStock),
      (icon: Icons.schedule_outlined, label: 'Next payout', value: d.upcomingPayout.rupee, color: ColorsPath.statusGreen, onTap: controller.openPayouts),
    ];
    return GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tiles.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8.h, crossAxisSpacing: 8.w, mainAxisExtent: 92.h),
      itemBuilder: (_, i) {
        final t = tiles[i];
        return AppCard(
          padding: EdgeInsets.all(10.w),
          radius: 16,
          onTap: t.onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: EdgeInsets.all(5.w),
                decoration: BoxDecoration(color: t.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9.r)),
                child: Icon(t.icon, size: 16.sp, color: t.color),
              ),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(t.value, maxLines: 1, style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w900, color: ColorsPath.textPrimary))),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(t.label, maxLines: 1, style: TextStyle(fontSize: 9.5.sp, color: ColorsPath.grey, fontWeight: FontWeight.w600))),
            ],
          ),
        );
      },
    );
  }

  Widget _action(IconData icon, String label, VoidCallback onTap) {
    return AppCard(
      onTap: onTap,
      padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 6.w),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(color: ColorsPath.pillBackground, shape: BoxShape.circle),
            child: Icon(icon, color: ColorsPath.primary, size: 22.sp),
          ),
          SizedBox(height: 6.h),
          Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
        ],
      ),
    );
  }

  Widget _reportCard(SupplierDashboard d) {
    return AppCard(
      onTap: controller.openReports,
      color: ColorsPath.navySurface,
      child: Row(
        children: [
          Icon(Icons.insights_rounded, color: ColorsPath.aquaBlue, size: 30.sp),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Monthly report', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
                Text('Earnings, orders, top products and subscribers by month',
                    style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.navyMutedText)),
              ],
            ),
          ),
          const StatusBadge('View', tone: BadgeTone.info),
        ],
      ),
    );
  }
}
