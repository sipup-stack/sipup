import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/motion/motion.dart';
import 'package:sipup_app/common_components/quantity_stepper/quantity_stepper.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/product.dart';
import 'package:sipup_app/screens/customer/cart/cart_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Shared photo animation: product card → product detail.
String productHeroTag(Product product) => 'product-${product.id}';

/// Product photo from the shop, or SipUp's own bottle / can picture (bottle
/// size follows the real size, cap colour follows the brand).
class ProductArtBox extends StatelessWidget {
  final Product product;
  final double height;
  final double? width;
  final double radius;

  const ProductArtBox({super.key, required this.product, this.height = 84, this.width, this.radius = 14});

  @override
  Widget build(BuildContext context) {
    final art = ProductPicture(
      brand: product.brand,
      sizeMl: product.sizeMl,
      isCan: product.isCan,
      height: height.h,
      width: width?.w ?? double.infinity,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius.r),
      child: product.image == null
          ? art
          : Image.network(
              product.image!,
              height: height.h,
              width: width?.w ?? double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => art,
              loadingBuilder: (_, child, progress) => progress == null ? child : art,
            ),
    );
  }
}

/// Bottle / can standing on a soft coloured background. Sizes in final pixels.
class ProductPicture extends StatelessWidget {
  final String brand;
  final int sizeMl;
  final bool isCan;
  final double height;
  final double width;

  const ProductPicture({super.key, required this.brand, required this.sizeMl, required this.isCan, required this.height, required this.width});

  static const _tints = [
    [Color(0xFFEFF6FF), Color(0xFFCFE4FF)],
    [Color(0xFFEDFBF8), Color(0xFFC9F0E8)],
    [Color(0xFFF3F1FF), Color(0xFFDDD8FF)],
  ];

  @override
  Widget build(BuildContext context) {
    final variant = isCan ? 0 : Art.variantOf(brand);
    final scale = isCan
        ? 0.84
        : sizeMl <= 350
            ? 0.66
            : sizeMl <= 600
                ? 0.74
                : sizeMl <= 1200
                    ? 0.84
                    : 0.9;
    final picture = height * scale;
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _tints[variant]),
      ),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            bottom: height * 0.035,
            child: Container(
              height: height * 0.05,
              width: picture * (isCan ? 0.62 : 0.40),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(height),
                boxShadow: [BoxShadow(color: ColorsPath.navySurface.withValues(alpha: 0.28), blurRadius: height * 0.06)],
              ),
            ),
          ),
          Padding(padding: EdgeInsets.only(bottom: height * 0.05), child: ArtImage(isCan ? Art.can : Art.bottles[variant], height: picture)),
        ],
      ),
    );
  }
}

/// Small "★ 4.5 (120)" chip.
class RatingChip extends StatelessWidget {
  final double rating;
  final int count;
  final bool dense;

  const RatingChip({super.key, required this.rating, this.count = 0, this.dense = false});

  @override
  Widget build(BuildContext context) {
    if (rating <= 0) {
      return Text('New', style: TextStyle(fontSize: 9.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary));
    }
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
      decoration: BoxDecoration(color: ColorsPath.statusGreen, borderRadius: BorderRadius.circular(6.r)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(rating.toStringAsFixed(1), style: TextStyle(fontSize: dense ? 9.sp : 10.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
          SizedBox(width: 2.w),
          Icon(Icons.star_rounded, size: dense ? 10.sp : 11.sp, color: ColorsPath.white),
          if (count > 0 && !dense) ...[
            SizedBox(width: 3.w),
            Text('($count)', style: TextStyle(fontSize: 9.sp, color: ColorsPath.white.withValues(alpha: 0.9))),
          ],
        ],
      ),
    );
  }
}

/// Ready-to-cart product card: photo, brand, size, shop (business) name,
/// rating, price / MRP and add stepper. Tap opens the product detail. Closed shops show "Shop closed".
class ProductTile extends StatelessWidget {
  final Product product;

  const ProductTile({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final cart = CartController.to;

    return Obx(() {
      final qty = cart.quantityOf(product);
      final added = qty > 0;
      final closed = !(product.shop?.isShopOpen ?? true);

      return Pressable(child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Get.toNamed(Routes.productDetail, arguments: product),
        child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(7.w),
        decoration: BoxDecoration(
          color: ColorsPath.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: added ? ColorsPath.primary : ColorsPath.border.withValues(alpha: 0.6),
            width: added ? 1.5 : 1,
          ),
          boxShadow: [BoxShadow(color: ColorsPath.navySurface.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Opacity(opacity: closed ? 0.45 : 1, child: Hero(tag: productHeroTag(product), child: ProductArtBox(product: product, height: 112, radius: 15))),
                Positioned(top: 6, left: 6, child: RatingChip(rating: product.rating, count: product.ratingCount, dense: true)),
                if (product.discountPercent != null)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                      decoration: BoxDecoration(color: ColorsPath.warningText, borderRadius: BorderRadius.circular(6.r)),
                      child: Text('${product.discountPercent}% OFF', style: TextStyle(fontSize: 8.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
                    ),
                  ),
                if (closed)
                  Positioned.fill(
                    child: Center(
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                        decoration: BoxDecoration(color: ColorsPath.textDark.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(8.r)),
                        child: Text('Shop closed', style: TextStyle(fontSize: 10.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 7.h),
            Text(
              product.brand.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 8.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary, letterSpacing: 0.4),
            ),
            Text(
              product.isCan ? '${product.sizeLabel} Refill' : 'Water ${product.sizeLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: ColorsPath.textPrimary),
            ),
            if (product.shop != null)
              InkWell(
                onTap: () => Get.toNamed(Routes.shopDetail, arguments: product.shop!.id),
                child: Row(
                  children: [
                    Icon(Icons.storefront_outlined, size: 11.sp, color: ColorsPath.grey),
                    SizedBox(width: 3.w),
                    Expanded(
                      child: Text(
                        [product.shopName, product.shop!.distanceLabel].where((s) => s.isNotEmpty).join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 9.5.sp, color: ColorsPath.grey, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (product.mrp != null && product.mrp! > product.price)
                        Text(
                          product.mrp!.rupee,
                          style: TextStyle(fontSize: 9.5.sp, color: ColorsPath.grey, decoration: TextDecoration.lineThrough),
                        ),
                      Text(product.price.rupee, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                    ],
                  ),
                ),
                if (closed)
                  Icon(Icons.lock_clock, size: 18.sp, color: ColorsPath.grey)
                else
                  AddToCartControl(quantity: qty, onAdd: () => cart.add(product), onRemove: () => cart.remove(product)),
              ],
            ),
          ],
        ),
      )));
    });
  }
}

/// 2-column responsive grid of [ProductTile]s (3 columns on tablets).
class ProductGrid extends StatelessWidget {
  final List<Product> products;

  const ProductGrid({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: products.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10.w,
            mainAxisSpacing: 10.h,
            mainAxisExtent: 218.h,
          ),
          itemBuilder: (_, index) => ProductTile(product: products[index]),
        );
      },
    );
  }
}
