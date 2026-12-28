import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/notification_bell/notification_bell.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/partner_models.dart';
import 'package:sipup_app/screens/partner/home/partner_home_controller.dart';
import 'package:sipup_app/screens/partner/shell/partner_shell_controller.dart';
import 'package:sipup_app/screens/partner/widgets/partner_order_card.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Delivery Partner home: online toggle, today's earning, open delivery
/// requests (Accept / Reject), the current delivery and my next orders.
class PartnerHomeScreen extends GetView<PartnerHomeController> {
  const PartnerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final state = controller.state.value;
      final profile = controller.repo.profile.value;

      return AppScaffold(
        onRefresh: controller.refreshData,
        header: AppHeader(
          eyebrow: 'Hello 👋',
          title: (profile?.name.isNotEmpty ?? false) ? profile!.name : 'Delivery Partner',
          subtitle: profile == null ? null : '${profile.vehicleLabel} · ${profile.vehicleNumber}',
          showBack: false,
          titleSize: 17,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleIconButton(
                icon: Icons.account_balance_wallet_outlined,
                tooltip: 'Earnings',
                onTap: () => PartnerShellController.to.changeTab(PartnerShellController.earningsTab),
              ),
              SizedBox(width: 8.w),
              const NotificationBell(),
            ],
          ),
        ),
        children: state != ViewState.success
            ? [
                StateView(
                  state: state,
                  onRetry: controller.load,
                  errorMessage: controller.errorMessage.value,
                  builder: (_) => const SizedBox.shrink(),
                ),
              ]
            : _content(),
      );
    });
  }

  List<Widget> _content() {
    final active = controller.active;
    final queue = controller.repo.assigned.where((o) => o.orderId != active?.orderId).toList();
    final online = controller.isOnline;
    final requests = controller.repo.requests.where((r) => r.secondsLeft() > 0).toList();

    return [
      _onlineCard(online),
      _todayCard(),
      if (requests.isNotEmpty) ...[
        SectionTitle('Delivery requests', subtitle: 'First to accept gets the order'),
        for (final r in requests) _requestCard(r),
      ],
      if (active != null) ...[
        const SectionTitle('Current delivery'),
        PartnerOrderCard(
          order: active,
          showStatus: true,
          onTap: controller.openDelivery,
          footer: GradientButton(
            text: 'Open delivery',
            height: 42,
            onPressed: controller.openDelivery,
          ),
        ),
      ],
      if (queue.isNotEmpty) ...[
        SectionTitle('My next orders', subtitle: '${queue.length} more after the current delivery'),
        for (final order in queue) PartnerOrderCard(order: order, showStatus: true),
      ],
      if (active == null && queue.isEmpty && requests.isEmpty)
        online
            ? InfoNote(
                'No request right now. SipUp sends requests for orders in pincode ${controller.homePincode}. '
                'Keep notifications on: the request rings even when the app is closed.',
                tone: BadgeTone.neutral,
                icon: Icons.hourglass_empty_rounded,
              )
            : const InfoNote(
                'You are offline. Go online to get delivery requests.',
                tone: BadgeTone.warning,
                icon: Icons.power_settings_new,
              ),
      SizedBox(height: 12.h),
    ];
  }

  Widget _onlineCard(bool online) {
    return AppCard(
      gradient: online ? const LinearGradient(colors: [ColorsPath.primaryBlue, ColorsPath.aquaBlue]) : null,
      color: ColorsPath.navySurface,
      borderColor: Colors.transparent,
      child: Row(
        children: [
          Container(
            height: 44.w,
            width: 44.w,
            decoration: BoxDecoration(
              color: ColorsPath.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(
              online ? Icons.delivery_dining : Icons.delivery_dining_outlined,
              color: ColorsPath.white,
              size: 22.sp,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  online ? 'You are online' : 'You are offline',
                  style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800, color: ColorsPath.white),
                ),
                SizedBox(height: 2.h),
                Text(
                  online
                      ? 'Getting requests for pincode ${controller.homePincode.isEmpty ? '—' : controller.homePincode}'
                      : 'Go online to start earning',
                  style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.navyMutedText),
                ),
              ],
            ),
          ),
          controller.isToggling.value
              ? SizedBox(
                  height: 22.w,
                  width: 22.w,
                  child: const CircularProgressIndicator(strokeWidth: 2.5, color: ColorsPath.white),
                )
              : Switch(
                  value: online,
                  activeThumbColor: ColorsPath.white,
                  activeTrackColor: ColorsPath.statusGreen,
                  onChanged: controller.toggleOnline,
                ),
        ],
      ),
    );
  }

  Widget _requestCard(DeliveryRequest r) {
    final busy = controller.busyRequest.value == r.orderId;
    return AppCard(
      onTap: busy ? null : () => controller.openRequest(r),
      borderColor: ColorsPath.primary.withValues(alpha: 0.35),
      child: Row(children: [
        CircleAvatar(
          radius: 20.r,
          backgroundColor: ColorsPath.pillBackground,
          child: Icon(Icons.notifications_active_outlined, color: ColorsPath.primary, size: 20.sp),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('#${r.orderNo} · ${r.earning.rupee}', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
            Text('${r.shopName} → ${r.dropArea} (${r.dropPincode})',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.sp, color: ColorsPath.textSecondary)),
          ]),
        ),
        busy
            ? SizedBox(width: 20.w, height: 20.w, child: const CircularProgressIndicator(strokeWidth: 2))
            : Text('View', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary)),
      ]),
    );
  }

  Widget _todayCard() {
    Widget tile(String label, String value, IconData icon, Color color) => Expanded(
          child: AppCard(
            child: Row(
              children: [
                Icon(icon, color: color, size: 22.sp),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value,
                        style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary),
                      ),
                      Text(label, style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

    return Row(
      children: [
        tile('Today\'s earning', controller.todayEarning.value.rupee, Icons.currency_rupee, ColorsPath.statusGreen),
        SizedBox(width: 10.w),
        tile('Deliveries today', '${controller.todayDeliveries.value}', Icons.check_circle_outline, ColorsPath.primary),
      ],
    );
  }
}
