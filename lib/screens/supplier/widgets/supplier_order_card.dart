import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/screens/supplier/widgets/supplier_detail_sheets.dart';
import 'package:sipup_app/screens/supplier/widgets/supplier_order_actions.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Supplier order card: id, type, customer/area, items, amount and the
/// action that fits the current status (Accept/Reject, Mark ready…).
/// Tap opens the full order detail.
class SupplierOrderCard extends StatelessWidget {
  final SupplierOrder order;

  const SupplierOrderCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final isNew = order.status.isNew;

    return AppCard(
      onTap: () => SupplierDetailSheets.order(order),
      padding: EdgeInsets.all(14.w),
      borderColor: isNew ? ColorsPath.warning.withValues(alpha: 0.6) : null,
      borderWidth: isNew ? 1.4 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#${order.id}',
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w800,
                  color: ColorsPath.textPrimary,
                ),
              ),
              SizedBox(width: 6.w),
              StatusBadge(order.kind.label, tone: order.kind.tone, fontSize: 8.5),
              const Spacer(),
              StatusBadge(order.status.label, tone: order.status.tone, fontSize: 8.5),
            ],
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              Icon(Icons.person_outline, size: 14.sp, color: ColorsPath.grey),
              SizedBox(width: 4.w),
              Expanded(
                child: Text(
                  [order.customerName, order.area, if (order.distanceKm > 0) '${order.distanceKm.toStringAsFixed(1)} km'].where((s) => s.isNotEmpty).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.sp, color: ColorsPath.textSecondary),
                ),
              ),
              Text(
                DateLabels.relative(order.placedAt),
                style: TextStyle(fontSize: 10.sp, color: ColorsPath.hintText),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.water_drop_outlined, size: 14.sp, color: ColorsPath.primary),
              SizedBox(width: 4.w),
              Expanded(
                child: Text(
                  order.itemsLine,
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w600,
                    color: ColorsPath.textPrimary,
                  ),
                ),
              ),
              Text(
                order.amount.rupee,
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

  List<Widget> _actions() {
    Widget wrap(Widget child) => Padding(padding: EdgeInsets.only(top: 12.h), child: child);

    switch (order.status) {
      case SupplierOrderStatus.newOrder:
        // 20L subscription day: the supplier delivers directly.
        if (order.kind == SupplierOrderKind.subscription) {
          return [
            wrap(
              GradientButton.success(
                text: 'Mark delivered',
                height: 40,
                onPressed: () => SupplierOrderActions.markDelivered(order),
              ),
            ),
          ];
        }
        return [wrap(Text('Waiting for SipUp to confirm this order', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)))];
      case SupplierOrderStatus.accepted:
        if (order.kind == SupplierOrderKind.subscription) {
          return [
            wrap(
              GradientButton.success(
                text: 'Mark delivered',
                height: 40,
                onPressed: () => SupplierOrderActions.markDelivered(order),
              ),
            ),
          ];
        }
        // Confirmed by SipUp: pack it. SipUp finds the delivery partner meanwhile.
        return [
          wrap(Row(children: [
            Icon(Icons.two_wheeler, size: 15.sp, color: ColorsPath.primary),
            SizedBox(width: 6.w),
            Expanded(
              child: Text(
                order.partnerName != null ? '${order.partnerName} will pick it up' : 'SipUp is assigning a delivery partner',
                style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey),
              ),
            ),
          ])),
          wrap(
            Row(
              children: [
                Expanded(
                  child: OutlinePillButton(
                    text: 'Out of stock',
                    color: ColorsPath.error,
                    height: 40,
                    onPressed: () => SupplierOrderActions.reject(order),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  flex: 2,
                  child: GradientButton(
                    text: 'Ready for pickup',
                    icon: Icons.inventory_2_outlined,
                    height: 40,
                    onPressed: () => SupplierOrderActions.markReady(order),
                  ),
                ),
              ],
            ),
          ),
        ];
      case SupplierOrderStatus.readyForPickup:
      case SupplierOrderStatus.pickedUp:
        return [
          wrap(
            Row(
              children: [
                Icon(Icons.two_wheeler, size: 15.sp, color: ColorsPath.primary),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    order.status == SupplierOrderStatus.readyForPickup
                        ? (order.partnerName == null
                            ? 'Waiting for delivery partner'
                            : '${order.partnerName} is coming to pick up')
                        : '${order.partnerName ?? 'Partner'} is delivering this order',
                    style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey),
                  ),
                ),
                if (order.partnerName != null)
                  TextButton.icon(
                    onPressed: () => SupplierOrderActions.track(order),
                    icon: Icon(Icons.timeline, size: 15.sp),
                    label: Text('Status', style: TextStyle(fontSize: 10.5.sp)),
                  ),
              ],
            ),
          ),
        ];
      case SupplierOrderStatus.delivered:
      case SupplierOrderStatus.rejected:
        return const [];
    }
  }
}
