import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/customer_order.dart';
import 'package:sipup_app/screens/customer/widgets/order_actions.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// One order in "My Orders" – adapts actions to the order type & status.
/// Tap opens the full order (every item, bill, address, partner).
class OrderCard extends StatelessWidget {
  final CustomerOrder order;

  const OrderCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => OrderActions.track(order),
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${order.id} · ${order.type.label}',
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w800,
                        color: ColorsPath.textPrimary,
                      ),
                    ),
                    Text(
                      _dateLine,
                      style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey),
                    ),
                  ],
                ),
              ),
              StatusBadge(order.statusLabel, tone: order.statusTone),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: Text(
                  order.itemsSummary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.textSecondary),
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                order.amount == 0 ? 'Quote pending' : order.amount.rupee,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w800,
                  color: ColorsPath.textPrimary,
                ),
              ),
            ],
          ),
          ..._actions(),
        ],
      ),
    );
  }

  String get _dateLine {
    if (order.status == OrderStatus.scheduled && order.scheduledFor != null) {
      return 'Delivery: ${DateLabels.full(order.scheduledFor!)}';
    }
    if (order.status == OrderStatus.delivered) {
      return '${DateLabels.short(order.placedAt)} · Delivered in ${order.deliveryMinutes} min';
    }
    return DateLabels.relative(order.placedAt);
  }

  /// One line that says what is happening right now.
  String get _progressLine {
    final rider = order.riderName;
    switch (order.status) {
      case OrderStatus.placed:
      case OrderStatus.scheduled:
        return 'SipUp is confirming your order';
      case OrderStatus.confirmed:
        return rider == null ? 'The shop is packing your water' : '$rider will deliver your order';
      case OrderStatus.packed:
        return rider == null ? 'Packed. A delivery partner is being assigned' : '$rider is going to the shop to pick it up';
      case OrderStatus.pickedUp:
      case OrderStatus.onTheWay:
        return '${rider ?? 'Your delivery partner'} is on the way';
      default:
        return order.status.label;
    }
  }

  List<Widget> _actions() {
    if (order.paymentReview != null) {
      return [
        SizedBox(height: 10.h),
        InfoNote(
          switch (order.paymentReview) {
            'waiting' => 'SipUp is checking your UPI payment. Your order is placed as soon as it is confirmed.',
            'rejected' => 'SipUp could not find your payment. ${order.paymentReviewNote}',
            _ => 'Pay with your UPI app and enter the UTR to place this order.',
          },
          tone: order.statusTone,
        ),
        if (order.needsUtr) ...[
          SizedBox(height: 10.h),
          GradientButton(
            text: order.paymentReview == 'rejected' ? 'Enter correct UTR' : 'Pay / enter UTR',
            height: 42,
            onPressed: () => OrderActions.enterUtr(order),
          ),
        ],
      ];
    }

    if ((order.type == OrderType.retail || order.type == OrderType.bulk) && order.status.isTrackable) {
      return [
        SizedBox(height: 10.h),
        InfoNote(
          _progressLine,
          tone: BadgeTone.success,
          icon: order.riderName == null ? Icons.schedule : Icons.delivery_dining,
        ),
        SizedBox(height: 10.h),
        GradientButton(text: 'Track Order', height: 42, onPressed: () => OrderActions.track(order)),
      ];
    }

    if (order.type == OrderType.retail && order.status == OrderStatus.delivered) {
      return [
        SizedBox(height: 8.h),
        const Divider(),
        SizedBox(height: 4.h),
        Row(
          children: [
            Expanded(
              child: order.rating != null
                  ? Row(
                      children: [
                        for (var i = 1; i <= 5; i++)
                          Icon(
                            i <= order.rating! ? Icons.star_rounded : Icons.star_outline_rounded,
                            size: 16.sp,
                            color: i <= order.rating! ? ColorsPath.warning : ColorsPath.hintText,
                          ),
                      ],
                    )
                  : TextButton(
                      onPressed: () => OrderActions.rate(order),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        alignment: Alignment.centerLeft,
                      ),
                      child: const Text('Rate order'),
                    ),
            ),
            OutlinePillButton(
              text: 'Reorder',
              icon: Icons.replay,
              height: 34,
              expand: false,
              onPressed: () => OrderActions.reorder(order),
            ),
          ],
        ),
      ];
    }

    if (order.canPay) {
      return [
        SizedBox(height: 10.h),
        InfoNote(
          'Your quote is ready: ${order.amount.rupee} for ${order.itemsSummary}.',
          tone: BadgeTone.violet,
        ),
        SizedBox(height: 10.h),
        GradientButton(
          text: 'Pay ${order.amount.rupee} & confirm',
          height: 42,
          onPressed: () => OrderActions.payQuote(order),
        ),
      ];
    }

    if (order.status == OrderStatus.quoteInReview) {
      return [
        SizedBox(height: 10.h),
        const InfoNote(
          'Our branding team will share the final quote on WhatsApp within 24 hours.',
          tone: BadgeTone.violet,
        ),
      ];
    }

    return const [];
  }
}
