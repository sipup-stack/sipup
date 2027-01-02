import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/banner_carousel/banner_carousel.dart';
import 'package:sipup_app/common_components/choice_chips/choice_chips.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/screens/customer/cart/cart_sheet.dart';
import 'package:sipup_app/screens/customer/catalog/catalog_controller.dart';
import 'package:sipup_app/screens/customer/widgets/address_picker_sheet.dart';
import 'package:sipup_app/screens/customer/widgets/product_tile.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Order Water: search, brand cards (incl. 20L Can), size / sort and the
/// products of every shop that delivers to the customer's locality.
class CatalogScreen extends GetView<CatalogController> {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AppScaffold(
        header: AppHeader(
          title: 'Order Water',
          subtitle: SessionService.to.activePincode.isEmpty ? 'Shops that deliver to you' : 'Shops delivering to ${SessionService.to.activePincode}',
          trailing: CircleIconButton(icon: Icons.location_on_outlined, onTap: () async {
            await AddressPickerSheet.show();
            controller.load();
          }),
        ),
        onRefresh: controller.load,
        floating: const CartSummaryBar(),
        children: [
          _searchField(),
          if (controller.query.value.isEmpty && controller.recentSearches.isNotEmpty) _recent(),
          if (controller.brands.isNotEmpty)
            BrandChipsRow(
              brands: controller.brands,
              selected: controller.brand.value,
              showAll: true,
              onAll: () => controller.selectBrand(null),
              onTap: controller.selectBrand,
            ),
          Row(
            children: [
              Expanded(
                child: ChipGroup(
                  options: CatalogController.sizeFilters,
                  scrollable: true,
                  isSelected: (i) => i == controller.sizeIndex.value,
                  onTap: (i) => controller.sizeIndex.value = i,
                ),
              ),
              PopupMenuButton<int>(
                tooltip: 'Sort',
                icon: Icon(Icons.sort, color: ColorsPath.primary, size: 22.sp),
                onSelected: (i) => controller.sortIndex.value = i,
                itemBuilder: (_) => [
                  for (var i = 0; i < CatalogController.sortOptions.length; i++)
                    CheckedPopupMenuItem(value: i, checked: controller.sortIndex.value == i, child: Text(CatalogController.sortOptions[i])),
                ],
              ),
            ],
          ),
          ..._results(),
          SizedBox(height: 70.h),
        ],
      ),
    );
  }

  Widget _searchField() {
    return TextField(
      controller: controller.searchController,
      onChanged: (v) => controller.query.value = v,
      textInputAction: TextInputAction.search,
      style: TextStyle(fontSize: 13.sp),
      decoration: InputDecoration(
        hintText: 'Search water, brand or shop',
        hintStyle: TextStyle(fontSize: 12.5.sp, color: ColorsPath.hintText),
        prefixIcon: Icon(Icons.search, color: ColorsPath.grey, size: 20.sp),
        suffixIcon: controller.query.value.isEmpty
            ? null
            : IconButton(
                icon: Icon(Icons.close, size: 18.sp),
                onPressed: () {
                  controller.searchController.clear();
                  controller.query.value = '';
                },
              ),
        filled: true,
        fillColor: ColorsPath.white,
        contentPadding: EdgeInsets.symmetric(vertical: 12.h),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30.r), borderSide: const BorderSide(color: ColorsPath.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30.r), borderSide: const BorderSide(color: ColorsPath.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30.r), borderSide: const BorderSide(color: ColorsPath.primary)),
      ),
    );
  }

  Widget _recent() {
    return Wrap(
      spacing: 6.w,
      runSpacing: 6.h,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(Icons.history, size: 15.sp, color: ColorsPath.grey),
        for (final r in controller.recentSearches.take(6))
          ActionChip(
            label: Text(r, style: TextStyle(fontSize: 11.sp)),
            onPressed: () => controller.applyRecent(r),
            visualDensity: VisualDensity.compact,
            backgroundColor: ColorsPath.white,
            side: const BorderSide(color: ColorsPath.border),
          ),
        TextButton(onPressed: controller.clearRecent, child: Text('Clear', style: TextStyle(fontSize: 11.sp))),
      ],
    );
  }

  List<Widget> _results() {
    if (controller.state.value != ViewState.success) {
      return [
        StateView(
          state: controller.state.value,
          onRetry: controller.load,
          errorMessage: controller.errorMessage.value,
          emptyIcon: Icons.water_drop_outlined,
          emptyTitle: 'No water found',
          emptyMessage: controller.query.value.isNotEmpty || controller.brand.value != null
              ? 'Try another brand or search word.'
              : 'No shop delivers to this location yet. Try another address.',
          emptyActionText: controller.query.value.isNotEmpty || controller.brand.value != null ? 'Clear filters' : 'Change location',
          onEmptyAction: controller.query.value.isNotEmpty || controller.brand.value != null ? controller.clearFilters : AddressPickerSheet.show,
          builder: (_) => const SizedBox.shrink(),
        ),
      ];
    }
    final items = controller.filtered;
    if (items.isEmpty) {
      return [
        MessageView(
                art: Art.drop,
          icon: Icons.filter_alt_off_outlined,
          title: 'Nothing in this size',
          message: 'Try another size.',
          actionText: 'Clear filters',
          onAction: controller.clearFilters,
        ),
      ];
    }
    return [
      Text('${items.length} products from shops near you', style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey, fontWeight: FontWeight.w600)),
      ProductGrid(products: items),
    ];
  }
}
