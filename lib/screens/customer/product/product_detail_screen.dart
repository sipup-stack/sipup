import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/expandable_text/expandable_text.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/motion/motion.dart';
import 'package:sipup_app/common_components/quantity_stepper/quantity_stepper.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/product.dart';
import 'package:sipup_app/data/models/product_detail.dart';
import 'package:sipup_app/data/repositories/catalog_repository.dart';
import 'package:sipup_app/screens/customer/cart/cart_controller.dart';
import 'package:sipup_app/screens/customer/cart/cart_sheet.dart';
import 'package:sipup_app/screens/customer/widgets/product_tile.dart';
import 'package:sipup_app/screens/customer/widgets/review_card.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Product detail (Flipkart / Blinkit style). Shows the tapped product at once
/// and fills in the description, photos, reviews and other shops from the API.
class ProductDetailController extends GetxController {
  ProductDetailController(Product initial) : product = initial.obs;

  final Rx<Product> product;
  final detail = Rxn<ProductDetail>();
  final error = ''.obs;
  final page = 0.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final id = product.value.id;
    try {
      error.value = '';
      final d = await CatalogRepository.to.product(id);
      if (product.value.id != id) return; // another shop was opened meanwhile
      product.value = d.product;
      detail.value = d;
    } on ApiException catch (e) {
      if (product.value.id == id) error.value = e.message;
    }
  }

  /// Same item at another shop: stay on this screen and load that listing.
  void openOffer(OtherShopOffer offer) {
    final p = product.value;
    product.value = Product(
      id: offer.productId,
      sku: p.sku,
      brand: p.brand,
      sizeMl: p.sizeMl,
      sizeText: p.sizeText,
      price: offer.price,
      mrp: offer.mrp,
      category: p.category,
      unitsPerCase: p.unitsPerCase,
      inStock: 0, // enabled once the real stock is loaded
      rating: offer.rating,
    );
    detail.value = null;
    page.value = 0;
    load();
  }

  bool get canOrder => product.value.isAvailable && (detail.value?.inStock ?? true);
}

/// The controller belongs to this widget (own tag), so a product opened from a
/// shop that was opened from another product never shares state.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final String _tag = UniqueKey().toString();
  late final Product _initial = Get.arguments as Product;
  late final ProductDetailController c = Get.put(ProductDetailController(_initial), tag: _tag);

  @override
  void initState() {
    super.initState();
    c; // create it before the first build
  }

  @override
  void dispose() {
    Get.delete<ProductDetailController>(tag: _tag);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final p = c.product.value;
      final d = c.detail.value;
      return AppScaffold(
        header: AppHeader(title: p.title, subtitle: p.shopName.isEmpty ? null : 'Sold by ${p.shopName}'),
        onRefresh: c.load,
        bottomBar: _bottomBar(p),
        children: [
          _gallery(p, d),
          _priceCard(p, d),
          if (d?.deliversToYou == false)
            const InfoNote('This shop does not deliver to your pincode. Check the other shops below.', tone: BadgeTone.warning),
          if (c.error.value.isNotEmpty)
            MessageView(icon: Icons.wifi_off_rounded, title: 'Could not load details', message: c.error.value, actionText: 'Try Again', onAction: c.load)
          else if (d == null)
            const SkeletonCards(count: 2)
          else
            ..._details(p, d),
        ],
      );
    });
  }

  // ---------------------------------------------------------------- Photos

  Widget _gallery(Product p, ProductDetail? d) {
    final images = d != null && d.images.isNotEmpty ? d.images : [if (p.image != null) p.image!];
    final Widget view = images.isEmpty
        ? ProductArtBox(product: p, height: 230, radius: 24)
        : SizedBox(
            height: 230.h,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24.r),
              child: PageView.builder(
                key: ValueKey('${p.id}-${images.length}'),
                itemCount: images.length,
                onPageChanged: (i) => c.page.value = i,
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => _openPhoto(images[i]),
                  child: ColoredBox(
                    color: ColorsPath.white,
                    child: Image.network(images[i], fit: BoxFit.contain, errorBuilder: (_, _, _) => ProductArtBox(product: p, height: 230, radius: 0)),
                  ),
                ),
              ),
            ),
          );
    return Column(
      children: [
        Hero(tag: productHeroTag(_initial), child: Material(type: MaterialType.transparency, child: view)),
        if (images.length > 1) ...[
          SizedBox(height: 8.h),
          Obx(() => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < images.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: EdgeInsets.symmetric(horizontal: 3.w),
                      width: i == c.page.value ? 18.w : 6.w,
                      height: 6.w,
                      decoration: BoxDecoration(
                        color: i == c.page.value ? ColorsPath.primary : ColorsPath.border,
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                    ),
                ],
              )),
        ],
      ],
    );
  }

  /// Full-screen photo with pinch zoom.
  void _openPhoto(String url) {
    Get.dialog<void>(
      Dialog.fullscreen(
        backgroundColor: ColorsPath.textDark,
        child: Stack(
          children: [
            Positioned.fill(child: InteractiveViewer(maxScale: 4, child: Center(child: Image.network(url)))),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.all(12.w),
                child: CircleIconButton(icon: Icons.close, onTap: () => Get.back<void>(), tooltip: 'Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- Name, price

  Widget _priceCard(Product p, ProductDetail? d) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(p.brand.toUpperCase(),
                    style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary, letterSpacing: 0.6)),
              ),
              RatingChip(rating: p.rating, count: p.ratingCount),
            ],
          ),
          SizedBox(height: 3.h),
          Text(p.title, style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(p.price.rupee, style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.w900, color: ColorsPath.textPrimary)),
              if (p.discountPercent != null) ...[
                Text('MRP ${p.mrp!.rupee}', style: TextStyle(fontSize: 12.sp, color: ColorsPath.grey, decoration: TextDecoration.lineThrough)),
                StatusBadge('${p.discountPercent}% OFF', tone: BadgeTone.success, fontSize: 10.5),
              ],
            ],
          ),
          if (d != null) ...[
            SizedBox(height: 8.h),
            if (!d.inStock)
              const StatusBadge('Out of stock', tone: BadgeTone.error)
            else if (p.inStock <= 10)
              StatusBadge('Only ${p.inStock} left', tone: BadgeTone.warning)
            else
              const StatusBadge('In stock', tone: BadgeTone.success, icon: Icons.check_circle_outline),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- Rest of the page

  List<Widget> _details(Product p, ProductDetail d) {
    final shop = p.shop;
    return [
      if (d.description.isNotEmpty)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('About this product', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
              SizedBox(height: 6.h),
              ExpandableText(
                d.description,
                lines: 4,
                showToggle: true,
                style: TextStyle(fontSize: 12.sp, color: ColorsPath.textSecondary, height: 1.5),
              ),
            ],
          ),
        ),
      if (d.highlights.isNotEmpty)
        SummaryCard(title: 'Product details', rows: [for (final h in d.highlights) KeyValueRow(h.label, h.value)]),
      if (shop != null)
        AppCard(
          onTap: () => Get.toNamed(Routes.shopDetail, arguments: shop.id),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14.r),
                child: SizedBox(
                  height: 52.w,
                  width: 52.w,
                  child: d.shopPhoto == null ? _shopIcon() : Image.network(d.shopPhoto!, fit: BoxFit.cover, errorBuilder: (_, _, _) => _shopIcon()),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(shop.name, style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                    Text([shop.area, shop.city].where((s) => s.isNotEmpty).join(', '), style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey)),
                    SizedBox(height: 4.h),
                    Row(children: [
                      RatingChip(rating: shop.rating, count: d.shopRatingCount, dense: true),
                      SizedBox(width: 6.w),
                      StatusBadge(shop.isShopOpen ? 'Open now' : 'Closed now', tone: shop.isShopOpen ? BadgeTone.success : BadgeTone.neutral),
                    ]),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: ColorsPath.grey, size: 22.sp),
            ],
          ),
        ),
      if (d.otherShops.isNotEmpty) ...[
        const SectionTitle('Also available at', subtitle: 'Same item, other shops near you'),
        for (final o in d.otherShops)
          AppCard(
            padding: EdgeInsets.all(12.w),
            onTap: () => c.openOffer(o),
            child: Row(
              children: [
                Icon(Icons.storefront_outlined, color: ColorsPath.primary, size: 20.sp),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o.shopName, style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w700, color: ColorsPath.textPrimary)),
                      Text([o.area, if (!o.isShopOpen) 'Closed now'].where((s) => s.isNotEmpty).join(' · '),
                          style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
                    ],
                  ),
                ),
                Text(o.price.rupee, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                Icon(Icons.chevron_right, color: ColorsPath.grey, size: 20.sp),
              ],
            ),
          ),
      ],
      if (d.reviews.isNotEmpty) ...[
        const SectionTitle('Customer reviews'),
        for (final r in d.reviews) ReviewCard(review: r),
      ],
    ];
  }

  Widget _shopIcon() => const ColoredBox(color: ColorsPath.pillBackground, child: Padding(padding: EdgeInsets.all(4), child: ArtImage(Art.shop)));

  // ---------------------------------------------------------------- Add to cart

  Widget _bottomBar(Product p) {
    final cart = CartController.to;
    return BottomActionBar(children: [
      Obx(() {
        final qty = cart.quantityOf(p);
        if (!c.canOrder) {
          final closed = !(p.shop?.isShopOpen ?? true);
          return GradientButton(text: closed ? 'Shop is closed now' : 'Not available now', icon: null);
        }
        if (qty == 0) {
          return GradientButton(text: 'Add to cart · ${p.price.rupee}', icon: Icons.add_shopping_cart, onPressed: () => cart.add(p));
        }
        return Row(
          children: [
            QuantityStepper(value: qty, size: 34, onIncrement: () => cart.add(p), onDecrement: () => cart.remove(p)),
            SizedBox(width: 14.w),
            Expanded(child: GradientButton(text: 'View cart · ${cart.itemTotal.rupee}', icon: Icons.shopping_bag_outlined, onPressed: CartSheet.show)),
          ],
        );
      }),
    ]);
  }
}
