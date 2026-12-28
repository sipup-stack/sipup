import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/stock_editor/stock_editor.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';
import 'package:sipup_app/screens/supplier/products/add_product_sheet.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Quick action "Stock update": change every product's stock, then save once.
class StockUpdateController extends GetxController {
  final repo = SupplierRepository.to;
  final changes = <String, int>{}.obs;
  final isSaving = false.obs;
  final search = ''.obs;

  @override
  void onInit() {
    super.onInit();
    if (repo.products.isEmpty) repo.loadProducts().ignore();
  }

  int stockOf(String id, int current) => changes[id] ?? current;

  void set(String id, int original, int value) {
    if (value == original) {
      changes.remove(id);
    } else {
      changes[id] = value;
    }
  }

  Future<void> save() async {
    if (changes.isEmpty) {
      Get.back<void>();
      return;
    }
    isSaving.value = true;
    try {
      await repo.saveAllStock(Map.of(changes));
      final n = changes.length;
      changes.clear();
      repo.loadDashboard().ignore();
      Get.back<void>();
      AppSnackbar.success('Stock saved', '$n product${n > 1 ? 's' : ''} updated');
    } on ApiException catch (e) {
      AppSnackbar.error('Could not save', e.message);
    } finally {
      isSaving.value = false;
    }
  }
}

class StockUpdateScreen extends GetView<StockUpdateController> {
  const StockUpdateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final q = controller.search.value.toLowerCase();
      final items = controller.repo.products.where((p) => q.isEmpty || p.title.toLowerCase().contains(q)).toList();
      return AppScaffold(
        header: const AppHeader(title: 'Stock update', subtitle: 'Tap − / + or type the exact number'),
        bottomBar: BottomActionBar(children: [
          GradientButton(
            text: controller.changes.isEmpty ? 'Done' : 'Save ${controller.changes.length} change${controller.changes.length > 1 ? 's' : ''}',
            icon: Icons.save_outlined,
            isLoading: controller.isSaving.value,
            onPressed: controller.isSaving.value ? null : controller.save,
          ),
        ]),
        onRefresh: controller.repo.loadProducts,
        spacing: 8,
        children: [
          TextField(
            onChanged: (v) => controller.search.value = v,
            decoration: InputDecoration(
              hintText: 'Search product',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: ColorsPath.white,
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30.r), borderSide: const BorderSide(color: ColorsPath.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30.r), borderSide: const BorderSide(color: ColorsPath.border)),
            ),
          ),
          if (items.isEmpty)
            MessageView(
              icon: Icons.inventory_2_outlined,
              title: 'No products',
              message: 'Add your first product to manage stock.',
              actionText: 'Add product',
              onAction: AddProductSheet.show,
            ),
          for (final p in items)
            AppCard(
              padding: EdgeInsets.fromLTRB(12.w, 10.h, 10.w, 10.h),
              borderColor: controller.changes.containsKey(p.id) ? ColorsPath.primary : null,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.title, style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                        Text(
                          controller.changes.containsKey(p.id) ? 'Was ${p.stock} · not saved yet' : (p.isOutOfStock ? 'Out of stock' : p.isLowStock ? 'Low stock' : 'In stock'),
                          style: TextStyle(
                            fontSize: 10.5.sp,
                            color: controller.changes.containsKey(p.id)
                                ? ColorsPath.primary
                                : p.isOutOfStock
                                    ? ColorsPath.error
                                    : p.isLowStock
                                        ? ColorsPath.warningText
                                        : ColorsPath.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StockEditor(
                    key: ValueKey(p.id),
                    value: controller.stockOf(p.id, p.stock),
                    onChanged: (v) => controller.set(p.id, p.stock, v),
                  ),
                ],
              ),
            ),
        ],
      );
    });
  }
}
