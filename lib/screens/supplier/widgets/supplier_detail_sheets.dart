import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/detail_sheet/detail_sheet.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/phone_launcher.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/screens/supplier/products/add_product_sheet.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Full details behind the supplier's order and product cards.
class SupplierDetailSheets {
  SupplierDetailSheets._();

  static void order(SupplierOrder o) {
    final mobile = o.customerMobile ?? '';
    DetailSheet.show(DetailSheet(
      title: '#${o.id}',
      badge: StatusBadge(o.status.label, tone: o.status.tone),
      bottom: o.isTrackable
          ? GradientButton(
              text: 'See order status',
              icon: Icons.timeline,
              onPressed: () {
                Get.back<void>();
                Get.toNamed(Routes.supplierOrderTracking, arguments: o);
              },
            )
          : null,
      children: [
        Text('Items', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
        for (final item in o.items)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 4.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.water_drop_outlined, size: 15.sp, color: ColorsPath.primary),
                SizedBox(width: 6.w),
                Expanded(child: Text(item, style: TextStyle(fontSize: 12.5.sp, color: ColorsPath.textPrimary))),
              ],
            ),
          ),
        Padding(padding: EdgeInsets.symmetric(vertical: 8.h), child: const Divider()),
        KeyValueRow('You earn', o.amount.rupee, emphasize: true, valueColor: ColorsPath.statusGreen),
        if (o.customerPaid > 0) KeyValueRow('Customer total (with delivery)', o.customerPaid.rupee),
        KeyValueRow('Order type', o.kind.label),
        KeyValueRow('Ordered on', '${DateLabels.full(o.placedAt)}, ${DateLabels.time(o.placedAt)}'),
        Padding(padding: EdgeInsets.symmetric(vertical: 6.h), child: const Divider()),
        DetailLine(
          icon: Icons.person_outline,
          label: 'Customer',
          value: o.customerName,
          trailing: mobile.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.call, color: ColorsPath.statusGreen),
                  tooltip: 'Call customer',
                  onPressed: () => PhoneLauncher.call(mobile, who: o.customerName),
                ),
        ),
        DetailLine(icon: Icons.location_on_outlined, label: 'Deliver to', value: o.address.isEmpty ? o.area : o.address),
        if (o.scheduledFor != null)
          DetailLine(
            icon: Icons.event_outlined,
            label: 'Delivery day',
            value: [DateLabels.full(o.scheduledFor!), if (o.timeSlot != null) o.timeSlot!].join(' · '),
          ),
        DetailLine(icon: Icons.two_wheeler, label: 'Delivery partner', value: o.partnerName ?? ''),
      ],
    ));
  }

  static void product(SupplierProduct p) {
    DetailSheet.show(DetailSheet(
      title: p.title,
      badge: StatusBadge(p.isActive ? 'Visible' : 'Hidden', tone: p.isActive ? BadgeTone.success : BadgeTone.neutral),
      bottom: GradientButton(
        text: 'Edit product',
        icon: Icons.edit_outlined,
        onPressed: () {
          Get.back<void>();
          AddProductSheet.show(existing: p);
        },
      ),
      children: [
        if (p.images.isNotEmpty)
          SizedBox(
            height: 130.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: p.images.length,
              separatorBuilder: (_, _) => SizedBox(width: 8.w),
              itemBuilder: (_, i) => ClipRRect(
                borderRadius: BorderRadius.circular(16.r),
                child: Image.network(
                  p.images[i],
                  width: 130.h,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(width: 130.h, color: ColorsPath.pillBackground, child: const Icon(Icons.broken_image_outlined)),
                ),
              ),
            ),
          ),
        SizedBox(height: 8.h),
        KeyValueRow('Price in app', p.appPrice == null ? 'Price pending' : p.appPrice!.rupee, emphasize: true),
        if (p.mrp != null) KeyValueRow('MRP', p.mrp!.rupee),
        KeyValueRow('You earn per unit', p.earningPerUnit.rupee),
        KeyValueRow('Stock', '${p.stock}'),
        KeyValueRow('Rating', p.ratingCount == 0 ? 'No ratings yet' : '${p.rating.toStringAsFixed(1)} ★ (${p.ratingCount})'),
        SizedBox(height: 8.h),
        DetailLine(icon: Icons.notes, label: 'Description', value: p.description.isEmpty ? 'Not added yet. Tap Edit product to add one.' : p.description),
      ],
    ));
  }
}
