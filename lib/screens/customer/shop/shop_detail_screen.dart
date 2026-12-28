import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/catalog_models.dart';
import 'package:sipup_app/data/repositories/catalog_repository.dart';
import 'package:sipup_app/screens/customer/cart/cart_sheet.dart';
import 'package:sipup_app/screens/customer/widgets/product_tile.dart';
import 'package:sipup_app/screens/customer/widgets/review_card.dart';
import 'package:sipup_app/screens/customer/widgets/shop_card.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Shop page: photo, business name, rating, address + map, products,
/// 20L subscription prices and reviews.
class ShopDetailController extends GetxController {
  ShopDetailController(this.shopId);

  final String shopId;
  final state = ViewState.loading.obs;
  final error = ''.obs;
  final detail = Rxn<ShopDetail>();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    try {
      detail.value = await CatalogRepository.to.shop(shopId);
      state.value = ViewState.success;
    } on ApiException catch (e) {
      error.value = e.message;
      state.value = ViewState.error;
    }
  }
}

/// The controller belongs to this widget (own tag): shop → product → another
/// shop opens a second shop page that must not reuse the first one's data.
class ShopDetailScreen extends StatefulWidget {
  const ShopDetailScreen({super.key});

  @override
  State<ShopDetailScreen> createState() => _ShopDetailScreenState();
}

class _ShopDetailScreenState extends State<ShopDetailScreen> {
  final String _tag = UniqueKey().toString();
  late final ShopDetailController controller = Get.put(ShopDetailController(Get.arguments?.toString() ?? ''), tag: _tag);

  @override
  void initState() {
    super.initState();
    controller; // create it before the first build
  }

  @override
  void dispose() {
    Get.delete<ShopDetailController>(tag: _tag);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final d = controller.detail.value;
      return AppScaffold(
        header: AppHeader(title: d?.shop.name ?? 'Shop'),
        onRefresh: controller.load,
        floating: const CartSummaryBar(),
        bottomBar: d != null && d.shop.offersSubscription
            ? BottomActionBar(children: [
                GradientButton(
                  text: 'Start 20L can subscription',
                  icon: Icons.autorenew,
                  onPressed: () => Get.toNamed(Routes.subscriptionPlan, arguments: d.shop),
                ),
              ])
            : null,
        children: d == null
            ? [
                StateView(
                  state: controller.state.value,
                  onRetry: controller.load,
                  errorMessage: controller.error.value,
                  builder: (_) => const SizedBox.shrink(),
                ),
              ]
            : _content(d),
      );
    });
  }

  List<Widget> _content(ShopDetail d) {
    final s = d.shop;
    return [
      Stack(
        children: [
          ShopPhoto(url: s.shopPhoto, height: 170, radius: 22),
          Positioned(
            left: 12,
            bottom: 12,
            child: Row(children: [
              StatusBadge(s.isShopOpen ? 'Open now' : 'Closed now', tone: s.isShopOpen ? BadgeTone.success : BadgeTone.neutral),
              if (s.isVerified) ...[SizedBox(width: 6.w), const StatusBadge('Verified', tone: BadgeTone.info, icon: Icons.verified)],
            ]),
          ),
        ],
      ),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(s.name, style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary))),
                RatingChip(rating: s.rating, count: s.reviews),
              ],
            ),
            SizedBox(height: 6.h),
            Text(s.address.isEmpty ? s.place : s.address, style: TextStyle(fontSize: 12.sp, color: ColorsPath.textSecondary)),
            if (s.distanceKm > 0) ...[
              SizedBox(height: 4.h),
              Text('${s.distanceKm.toStringAsFixed(1)} km from your address', style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey)),
            ],
          ],
        ),
      ),
      if (s.offersSubscription && s.canPriceByMonths.isNotEmpty) ...[
        const SectionTitle('20L can subscription', subtitle: 'Price per can, delivered by the shop'),
        Row(
          children: [
            for (final e in (s.canPriceByMonths.entries.toList()..sort((a, b) => a.key.compareTo(b.key))))
              Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: 8.w),
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  decoration: BoxDecoration(
                    color: ColorsPath.pillBackground,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: ColorsPath.pillBorder),
                  ),
                  child: Column(children: [
                    Text('${e.key} months', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey, fontWeight: FontWeight.w600)),
                    Text(e.value.rupee, style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary)),
                    Text('per can', style: TextStyle(fontSize: 9.5.sp, color: ColorsPath.grey)),
                  ]),
                ),
              ),
          ],
        ),
      ],
      SectionTitle('Products', subtitle: '${d.products.length} items in stock'),
      if (d.products.isEmpty)
        const MessageView(icon: Icons.inventory_2_outlined, title: 'No products listed', message: 'This shop has not listed products yet.')
      else
        ProductGrid(products: d.products),
      if (d.reviews.isNotEmpty) ...[
        const SectionTitle('Customer reviews'),
        for (final r in d.reviews) ReviewCard(review: r),
      ],
      SizedBox(height: 70.h),
    ];
  }
}
