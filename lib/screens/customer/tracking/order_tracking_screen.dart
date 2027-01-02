import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/detail_sheet/detail_sheet.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/order_timeline/order_timeline.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/customer_order.dart';
import 'package:sipup_app/screens/customer/tracking/order_tracking_controller.dart';
import 'package:sipup_app/screens/customer/widgets/order_actions.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Order status, Flipkart style: status card, vertical timeline, delivery
/// partner, delivery code and the order summary. No map.
class OrderTrackingScreen extends GetView<OrderTrackingController> {
  const OrderTrackingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorsPath.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Order details',
              trailing: CircleIconButton(icon: Icons.support_agent, tooltip: 'Help', onTap: controller.needHelp),
            ),
            Expanded(
              child: Obx(() {
                final order = controller.order.value;
                if (order == null) {
                  return controller.loading.value ? const Center(child: CircularProgressIndicator()) : const Center(child: Text('Order not found'));
                }
                return RefreshIndicator(
                  onRefresh: controller.refreshOrder,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
                    children: [
                      _statusCard(order),
                      SizedBox(height: 12.h),
                      if (order.paymentReview == null && order.deliveryCode.isNotEmpty && !controller.isDelivered && !controller.isCancelled) ...[
                        _codeCard(order),
                        SizedBox(height: 12.h),
                      ],
                      AppCard(child: OrderTimeline(steps: controller.timeline, cancelled: controller.isCancelled)),
                      SizedBox(height: 12.h),
                      if (controller.hasPartner && !controller.isCancelled) ...[
                        _partnerCard(),
                        SizedBox(height: 12.h),
                      ],
                      _orderCard(order),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusCard(CustomerOrder order) {
    final reviewing = order.paymentReview != null;
    final color = controller.isCancelled ? ColorsPath.error : reviewing ? ColorsPath.warningText : ColorsPath.statusGreen;
    final live = !controller.isCancelled && !controller.isDelivered && !reviewing;
    final riding = order.status == OrderStatus.pickedUp || order.status == OrderStatus.onTheWay;
    return Container(
      padding: EdgeInsets.fromLTRB(14.w, 14.h, live ? 6.w : 14.w, 14.h),
      decoration: BoxDecoration(
        color: color,
        gradient: live ? const LinearGradient(colors: [Color(0xFF0B4FD0), ColorsPath.primaryBlue, ColorsPath.aquaBlue]) : null,
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Row(
        children: [
          if (!live) Icon(controller.isCancelled ? Icons.cancel_outlined : controller.isDelivered ? Icons.check_circle_outline : Icons.hourglass_top_rounded, color: ColorsPath.white, size: 30.sp),
          if (!live) SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(controller.headline, style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
                SizedBox(height: 2.h),
                Text(
                  controller.isDelivered || controller.isCancelled || reviewing
                      ? 'Order #${order.id}'
                      : 'Usually delivered in ${order.deliveryMinutes}–${order.deliveryMinutes + 10} min after confirmation',
                  style: TextStyle(fontSize: 11.sp, color: ColorsPath.white.withValues(alpha: 0.92)),
                ),
              ],
            ),
          ),
          if (live) RidingScooter(height: 74.h, moving: riding),
        ],
      ),
    );
  }

  Widget _partnerCard() {
    return AppCard(
      child: Row(
        children: [
          CircleAvatar(
            radius: 22.r,
            backgroundColor: ColorsPath.primary,
            child: Icon(Icons.delivery_dining, color: ColorsPath.white, size: 24.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(controller.riderName ?? 'Delivery partner', style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                Text(controller.riderVehicle ?? 'SipUp delivery partner', style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey)),
              ],
            ),
          ),
          Material(
            color: ColorsPath.statusGreen,
            shape: const CircleBorder(),
            child: IconButton(icon: Icon(Icons.call, color: ColorsPath.white, size: 20.sp), tooltip: 'Call partner', onPressed: controller.callRider),
          ),
        ],
      ),
    );
  }

  Widget _codeCard(CustomerOrder order) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: ColorsPath.white,
        border: Border.all(color: ColorsPath.primary.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline, color: ColorsPath.primary, size: 22.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: Text('Share this code with the partner at your door', style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.textSecondary)),
          ),
          Text(order.deliveryCode, style: TextStyle(fontSize: 22.sp, letterSpacing: 4, fontWeight: FontWeight.w900, color: ColorsPath.primary)),
        ],
      ),
    );
  }

  /// Everything about the order, nothing cut off.
  Widget _orderCard(CustomerOrder order) {
    final refund = order.refundAmount;
    return Column(
      children: [
        SummaryCard(
          title: 'Items & bill',
          rows: [
            for (final l in order.lines) KeyValueRow('${l.title} × ${l.quantity}', l.amount == 0 ? '' : l.amount.rupee),
            if (order.subtotal > 0) KeyValueRow('Delivery fee', order.deliveryFee == 0 ? 'FREE' : order.deliveryFee.rupee, valueColor: order.deliveryFee == 0 ? ColorsPath.statusGreen : null),
          ],
          total: KeyValueRow(order.paymentReview == null ? 'Total' : 'To pay', order.amount.rupee, emphasize: true),
        ),
        SizedBox(height: 12.h),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Order details', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
              DetailLine(icon: Icons.tag, label: 'Order number', value: '#${order.id} · ${order.type.label}'),
              DetailLine(icon: Icons.schedule, label: 'Ordered on', value: '${DateLabels.full(order.placedAt)}, ${DateLabels.time(order.placedAt)}'),
              if (order.scheduledFor != null)
                DetailLine(icon: Icons.event_outlined, label: 'Delivery day', value: [DateLabels.full(order.scheduledFor!), if (order.timeSlot != null) order.timeSlot!].join(' · ')),
              DetailLine(icon: Icons.storefront_outlined, label: 'Shop', value: [order.supplierName, order.supplierArea].where((s) => s.isNotEmpty).join(', ')),
              DetailLine(icon: Icons.location_on_outlined, label: 'Deliver to', value: order.address),
              DetailLine(icon: Icons.payments_outlined, label: 'Payment', value: _payment(order)),
              if (refund > 0)
                DetailLine(icon: Icons.undo, label: 'Refund', value: '${refund.rupee} · ${order.refundStatus == 'processed' ? 'sent to your account' : 'in progress'}'),
            ],
          ),
        ),
        if (order.needsUtr) ...[
          SizedBox(height: 12.h),
          GradientButton(text: order.paymentReview == 'rejected' ? 'Enter correct UTR' : 'Pay / enter UTR', onPressed: () => OrderActions.enterUtr(order)),
        ] else if (controller.isDelivered && order.type == OrderType.retail) ...[
          SizedBox(height: 12.h),
          Row(children: [
            if (order.rating == null) ...[
              Expanded(child: OutlinePillButton(text: 'Rate order', icon: Icons.star_outline_rounded, onPressed: () => OrderActions.rate(order))),
              SizedBox(width: 10.w),
            ],
            Expanded(child: GradientButton(text: 'Reorder', icon: Icons.replay, height: 44, onPressed: () => OrderActions.reorder(order))),
          ]),
        ],
      ],
    );
  }

  String _payment(CustomerOrder order) => switch (order.paymentReview) {
        'unpaid' => 'UPI app · UTR not sent yet',
        'waiting' => 'UPI app · SipUp is checking the UTR',
        'rejected' => 'UPI app · payment not found. ${order.paymentReviewNote}',
        _ => switch (order.paymentStatus) {
            'refunded' => 'Refunded',
            'failed' => 'Payment failed',
            'pending' => 'Payment pending',
            _ => 'Paid online',
          },
      };
}
