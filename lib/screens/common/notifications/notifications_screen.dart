import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/account_models.dart';
import 'package:sipup_app/data/models/user_role.dart';
import 'package:sipup_app/data/repositories/account_repository.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

class NotificationsController extends GetxController {
  final repo = AccountRepository.to;
  final state = ViewState.loading.obs;
  final error = ''.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (repo.notifications.isEmpty) state.value = ViewState.loading;
    try {
      await repo.loadNotifications();
      state.value = repo.notifications.isEmpty ? ViewState.empty : ViewState.success;
    } on ApiException catch (e) {
      error.value = e.message;
      state.value = ViewState.error;
    }
  }

  /// Opens what the notification is about (order tracking / orders tab …).
  void open(AppNotification n) {
    repo.markRead(n);
    final role = SessionService.to.role.value;
    final orderId = n.orderId;
    if (role == UserRole.customer && orderId != null && n.type == 'order') {
      Get.toNamed(Routes.orderTracking, arguments: orderId);
    } else if (role == UserRole.customer && n.type == 'refund') {
      Get.toNamed(Routes.refunds);
    } else if (n.type == 'support') {
      Get.toNamed(Routes.helpSupport);
    } else if (role == UserRole.supplier && n.type == 'payout') {
      Get.toNamed(Routes.supplierPayouts);
    }
  }

  Future<void> clearAll() async {
    final ok = await AppDialogs.confirm(title: 'Clear all?', message: 'All notifications will be removed.', confirmText: 'Clear');
    if (!ok) return;
    await repo.clearAll();
    state.value = ViewState.empty;
  }
}

/// Bell icon → notifications for the current app (customer / supplier / partner).
class NotificationsScreen extends GetView<NotificationsController> {
  const NotificationsScreen({super.key});

  static const _icons = {
    'order': Icons.local_shipping_outlined,
    'subscription': Icons.autorenew,
    'payment': Icons.payments_outlined,
    'refund': Icons.currency_rupee,
    'verification': Icons.verified_outlined,
    'payout': Icons.account_balance_outlined,
    'support': Icons.support_agent,
    'stock': Icons.inventory_2_outlined,
    'promo': Icons.campaign_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final repo = controller.repo;
    return Obx(
      () => AppScaffold(
        header: AppHeader(
          title: 'Notifications',
          trailing: repo.notifications.isEmpty
              ? null
              : PopupMenuButton<String>(
                  onSelected: (v) => v == 'read' ? repo.markAllRead() : controller.clearAll(),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'read', child: Text('Mark all as read')),
                    PopupMenuItem(value: 'clear', child: Text('Clear all')),
                  ],
                ),
        ),
        onRefresh: controller.load,
        spacing: 8,
        children: controller.state.value == ViewState.success && repo.notifications.isNotEmpty
            ? [for (final n in repo.notifications) _tile(n)]
            : [
                StateView(
                  state: repo.notifications.isEmpty && controller.state.value == ViewState.success ? ViewState.empty : controller.state.value,
                  onRetry: controller.load,
                  errorMessage: controller.error.value,
                  emptyIcon: Icons.notifications_off_outlined,
                  emptyTitle: 'No notifications yet',
                  emptyMessage: 'Order updates, offers and account alerts will show here.',
                  builder: (_) => const SizedBox.shrink(),
                ),
              ],
      ),
    );
  }

  Widget _tile(AppNotification n) {
    return Material(
      color: n.isRead ? ColorsPath.white : ColorsPath.pillBackground,
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(16.r),
        onTap: () => controller.open(n),
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(8.w),
                decoration: BoxDecoration(color: ColorsPath.white, shape: BoxShape.circle, border: Border.all(color: ColorsPath.border)),
                child: Icon(_icons[n.type] ?? Icons.notifications_none, size: 18.sp, color: ColorsPath.primary),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(n.title,
                              style: TextStyle(fontSize: 13.sp, fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800, color: ColorsPath.textPrimary)),
                        ),
                        Text(DateLabels.relative(n.createdAt), style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey)),
                      ],
                    ),
                    if (n.body.isNotEmpty) ...[
                      SizedBox(height: 3.h),
                      Text(n.body, style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.textSecondary, height: 1.35)),
                    ],
                  ],
                ),
              ),
              if (!n.isRead)
                Container(
                  margin: EdgeInsets.only(left: 6.w, top: 4.h),
                  width: 8.w,
                  height: 8.w,
                  decoration: const BoxDecoration(color: ColorsPath.primary, shape: BoxShape.circle),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
