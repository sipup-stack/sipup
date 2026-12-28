import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/detail_sheet/detail_sheet.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/partner_models.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Pickup → drop summary with earning (requests, active job and history).
class PartnerOrderCard extends StatelessWidget {
  final PartnerOrder order;
  final Widget? footer;
  final VoidCallback? onTap;
  final bool showStatus;

  const PartnerOrderCard({
    super.key,
    required this.order,
    this.footer,
    this.onTap,
    this.showStatus = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap ?? () => _showDetail(order),
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#${order.id}',
                style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary),
              ),
              SizedBox(width: 6.w),
              if (order.isBulk) const StatusBadge('Bulk', tone: BadgeTone.neutral),
              if (showStatus) ...[
                SizedBox(width: 6.w),
                StatusBadge(order.status.label, tone: order.status.tone),
              ],
              const Spacer(),
              Text(
                order.earning.rupee,
                style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800, color: ColorsPath.statusGreen),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          _stop(Icons.storefront, ColorsPath.navySurface, order.pickup?.name ?? 'Shop', order.pickup?.address ?? ''),
          Padding(
            padding: EdgeInsets.only(left: 9.w),
            child: Container(height: 14.h, width: 2, color: ColorsPath.border),
          ),
          _stop(Icons.location_on, ColorsPath.error, order.drop.name, order.drop.address),
          SizedBox(height: 10.h),
          Text(
            [order.itemsLine, if (order.distanceKm > 0) '${order.distanceKm.toStringAsFixed(1)} km'].join(' · '),
            style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey),
          ),
          if (footer != null) ...[SizedBox(height: 12.h), footer!],
        ],
      ),
    );
  }

  /// Full order: every item, both addresses, earning and times.
  static void _showDetail(PartnerOrder o) {
    DetailSheet.show(DetailSheet(
      title: '#${o.id}',
      badge: StatusBadge(o.status.label, tone: o.status.tone),
      children: [
        KeyValueRow('You earn', o.earning.rupee, emphasize: true, valueColor: ColorsPath.statusGreen),
        KeyValueRow('Ordered on', DateLabels.relative(o.placedAt)),
        if (o.deliveredAt != null) KeyValueRow('Delivered', DateLabels.relative(o.deliveredAt!)),
        const Divider(),
        DetailLine(icon: Icons.water_drop_outlined, label: 'Items', value: o.items.join('\n')),
        DetailLine(icon: Icons.storefront_outlined, label: 'Pick up', value: [o.pickup?.name ?? '', o.pickup?.address ?? ''].where((s) => s.isNotEmpty).join('\n')),
        DetailLine(
          icon: Icons.location_on_outlined,
          label: 'Deliver to',
          value: [o.drop.name, o.drop.address, if (o.drop.landmark.isNotEmpty) 'Near ${o.drop.landmark}'].where((s) => s.isNotEmpty).join('\n'),
        ),
      ],
    ));
  }

  Widget _stop(IconData icon, Color color, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20.sp, color: color),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: ColorsPath.textPrimary),
              ),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
