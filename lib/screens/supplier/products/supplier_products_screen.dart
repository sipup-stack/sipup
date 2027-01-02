import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/choice_chips/choice_chips.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/common_components/stock_editor/stock_editor.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/screens/supplier/products/add_product_sheet.dart';
import 'package:sipup_app/screens/supplier/products/supplier_products_controller.dart';
import 'package:sipup_app/screens/supplier/widgets/supplier_detail_sheets.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Products & stock: list, add, edit, stock (+/- or type), hide / delete.
class SupplierProductsScreen extends GetView<SupplierProductsController> {
  const SupplierProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = controller.visible;
      return AppScaffold(
        header: AppHeader(
          title: 'Products & stock',
          subtitle: '${controller.repo.products.length} products',
          showBack: false,
          titleSize: 20,
          trailing: CircleIconButton(icon: Icons.add, onTap: AddProductSheet.show, tooltip: 'Add product'),
        ),
        onRefresh: controller.refreshData,
        children: [
          Row(
            children: [
              Expanded(
                child: ChipGroup(
                  options: SupplierProductsController.filters,
                  scrollable: true,
                  isSelected: (i) => i == controller.filterIndex.value,
                  onTap: (i) => controller.filterIndex.value = i,
                ),
              ),
              TextButton.icon(
                onPressed: () => Get.toNamed(Routes.supplierStock),
                icon: Icon(Icons.edit_note, size: 18.sp),
                label: Text('Bulk stock', style: TextStyle(fontSize: 11.5.sp)),
              ),
            ],
          ),
          if (items.isEmpty)
            MessageView(
                art: Art.hero,
              icon: Icons.inventory_2_outlined,
              title: controller.filterIndex.value == 0 ? 'No products yet' : 'Nothing here',
              message: 'Add the water bottles and cans you sell. Customers within 2 km will see them.',
              actionText: 'Add product',
              onAction: AddProductSheet.show,
            )
          else
            for (final p in items) _ProductCard(product: p, controller: controller),
        ],
      );
    });
  }
}

class _ProductCard extends StatelessWidget {
  final SupplierProduct product;
  final SupplierProductsController controller;

  const _ProductCard({required this.product, required this.controller});

  @override
  Widget build(BuildContext context) {
    final p = product;
    return AppCard(
      onTap: () => SupplierDetailSheets.product(p),
      padding: EdgeInsets.all(12.w),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12.r),
                child: SizedBox(
                  width: 58.w,
                  height: 58.w,
                  child: p.image != null
                      ? Image.network(p.image!, fit: BoxFit.cover, errorBuilder: (_, _, _) => _art(p))
                      : _art(p),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.title, style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                    SizedBox(height: 2.h),
                    Wrap(
                      spacing: 6.w,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(p.appPrice == null ? 'Price pending' : p.appPrice!.rupee,
                            style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary)),
                        if (p.mrp != null)
                          Text('MRP ${p.mrp!.rupee}', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey, decoration: TextDecoration.lineThrough)),
                        if (p.rating > 0) Text('★ ${p.rating.toStringAsFixed(1)}', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.statusGreen, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    Text('You earn ${p.earningPerUnit.rupee} / unit', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.textSecondary)),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, size: 20.sp, color: ColorsPath.grey),
                onSelected: (v) {
                  if (v == 'edit') AddProductSheet.show(existing: p);
                  if (v == 'hide') controller.toggleActive(p, !p.isActive);
                  if (v == 'delete') controller.delete(p);
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit product')),
                  PopupMenuItem(value: 'hide', child: Text(p.isActive ? 'Hide from customers' : 'Show to customers')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: ColorsPath.error))),
                ],
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              if (!p.isActive)
                const StatusBadge('Hidden', tone: BadgeTone.neutral)
              else if (p.isOutOfStock)
                const StatusBadge('Out of stock', tone: BadgeTone.error)
              else if (p.isLowStock)
                const StatusBadge('Low stock', tone: BadgeTone.warning)
              else
                const StatusBadge('In stock', tone: BadgeTone.success),
              const Spacer(),
              StockEditor(value: p.stock, onChanged: (v) => controller.setStock(p, v)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _art(SupplierProduct p) => Container(
        color: ColorsPath.pillBackground,
        alignment: Alignment.center,
        child: ArtImage(p.isCan ? Art.can : Art.bottles[Art.variantOf(p.brand)], height: 46.w),
      );
}
