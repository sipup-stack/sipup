import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/choice_chips/choice_chips.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/subscription.dart';
import 'package:sipup_app/data/repositories/catalog_repository.dart';
import 'package:sipup_app/screens/customer/widgets/shop_card.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// "Explore subscriptions": 20L can subscription shops in the locality / city.
class ExploreSubscriptionsController extends GetxController {
  static const sorts = ['Nearest', 'Top rated', 'Lowest price'];

  final state = ViewState.loading.obs;
  final error = ''.obs;
  final shops = <WaterSupplier>[].obs;
  final sortIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (shops.isEmpty) state.value = ViewState.loading;
    try {
      shops.assignAll(await CatalogRepository.to.subscriptionSuppliers());
      state.value = shops.isEmpty ? ViewState.empty : ViewState.success;
    } on ApiException catch (e) {
      error.value = e.message;
      state.value = ViewState.error;
    }
  }

  List<WaterSupplier> get sorted {
    final list = List<WaterSupplier>.of(shops);
    switch (sortIndex.value) {
      case 1:
        list.sort((a, b) => b.rating.compareTo(a.rating));
      case 2:
        list.sort((a, b) => (a.fromPrice ?? 9999).compareTo(b.fromPrice ?? 9999));
      default:
        list.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    }
    return list;
  }

  void subscribe(WaterSupplier shop) => Get.toNamed(Routes.subscriptionPlan, arguments: shop);
}

class ExploreSubscriptionsScreen extends GetView<ExploreSubscriptionsController> {
  const ExploreSubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AppScaffold(
        header: const AppHeader(title: '20L can subscriptions', subtitle: 'Verified shops in your area'),
        onRefresh: controller.load,
        children: [
          ChipGroup(
            options: ExploreSubscriptionsController.sorts,
            scrollable: true,
            isSelected: (i) => i == controller.sortIndex.value,
            onTap: (i) => controller.sortIndex.value = i,
          ),
          if (controller.state.value != ViewState.success)
            StateView(
              state: controller.state.value,
              onRetry: controller.load,
              errorMessage: controller.error.value,
              emptyIcon: Icons.storefront_outlined,
              emptyTitle: 'No subscription shops yet',
              emptyMessage: 'No shop near this address gives 20L can subscriptions yet. Try another address.',
              builder: (_) => const SizedBox.shrink(),
            )
          else ...[
            Text('${controller.shops.length} shops deliver 20L cans near you',
                style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey, fontWeight: FontWeight.w600)),
            for (final shop in controller.sorted) ShopListCard(shop: shop, onSubscribe: () => controller.subscribe(shop)),
          ],
        ],
      ),
    );
  }
}
