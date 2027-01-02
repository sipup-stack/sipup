import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/data/models/subscription.dart';
import 'package:sipup_app/screens/customer/widgets/product_tile.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Shop photo (from verification) or a storefront placeholder.
class ShopPhoto extends StatelessWidget {
  final String? url;
  final double height;
  final double? width;
  final double radius;

  const ShopPhoto({super.key, this.url, this.height = 90, this.width, this.radius = 14});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height.h,
      width: width?.w ?? double.infinity,
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFEFF6FF), Color(0xFFC9E2FF)])),
      alignment: Alignment.bottomCenter,
      padding: EdgeInsets.only(top: (height * 0.08).h, bottom: (height * 0.03).h),
      child: const ArtImage(Art.shop),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius.r),
      child: url == null
          ? placeholder
          : Image.network(url!, height: height.h, width: width?.w ?? double.infinity, fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder),
    );
  }
}

/// Home: horizontal card of a nearby 20L subscription shop.
class ShopMiniCard extends StatelessWidget {
  final WaterSupplier shop;

  const ShopMiniCard({super.key, required this.shop});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.toNamed(Routes.shopDetail, arguments: shop.id),
      child: Container(
        width: 168.w,
        padding: EdgeInsets.all(8.w),
        decoration: BoxDecoration(
          color: ColorsPath.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: ColorsPath.border.withValues(alpha: 0.7)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ShopPhoto(url: shop.shopPhoto, height: 82),
                Positioned(top: 6, left: 6, child: RatingChip(rating: shop.rating, count: shop.reviews, dense: true)),
                if (shop.isPromoted) const Positioned(top: 6, right: 6, child: StatusBadge('Featured', tone: BadgeTone.violet)),
              ],
            ),
            SizedBox(height: 7.h),
            Text(shop.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
            SizedBox(height: 2.h),
            Text(
              [shop.place, if (shop.distanceKm > 0) '${shop.distanceKm.toStringAsFixed(1)} km'].where((s) => s.isNotEmpty).join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey),
            ),
            SizedBox(height: 5.h),
            if (shop.fromPrice != null)
              Text('20L can from ₹${shop.fromPrice}', style: TextStyle(fontSize: 10.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary)),
          ],
        ),
      ),
    );
  }
}

/// Explore subscriptions: full-width shop card (photo, business name, place, rating).
class ShopListCard extends StatelessWidget {
  final WaterSupplier shop;
  final VoidCallback? onSubscribe;

  const ShopListCard({super.key, required this.shop, this.onSubscribe});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.toNamed(Routes.shopDetail, arguments: shop.id),
      child: Container(
        decoration: BoxDecoration(
          color: ColorsPath.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: ColorsPath.border.withValues(alpha: 0.7)),
          boxShadow: [BoxShadow(color: ColorsPath.primary.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                ShopPhoto(url: shop.shopPhoto, height: 130, radius: 20),
                Positioned(
                  left: 10,
                  top: 10,
                  child: Row(children: [
                    if (shop.isVerified) const StatusBadge('Verified', tone: BadgeTone.success, icon: Icons.verified),
                    if (shop.isPromoted) ...[SizedBox(width: 6.w), const StatusBadge('Featured', tone: BadgeTone.violet)],
                    if (shop.isNew) ...[SizedBox(width: 6.w), const StatusBadge('New')],
                  ]),
                ),
                if (!shop.isShopOpen)
                  Positioned(right: 10, top: 10, child: const StatusBadge('Closed now', tone: BadgeTone.neutral)),
              ],
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 14.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(shop.name,
                            style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                      ),
                      RatingChip(rating: shop.rating, count: shop.reviews),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 13.sp, color: ColorsPath.grey),
                      SizedBox(width: 3.w),
                      Expanded(
                        child: Text(
                          [shop.place, if (shop.distanceKm > 0) '${shop.distanceKm.toStringAsFixed(1)} km away'].where((s) => s.isNotEmpty).join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey),
                        ),
                      ),
                    ],
                  ),
                  if (shop.tags.isNotEmpty) ...[
                    SizedBox(height: 8.h),
                    Wrap(spacing: 6.w, runSpacing: 4.h, children: [for (final t in shop.tags) StatusBadge(t, tone: BadgeTone.info)]),
                  ],
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      Expanded(
                        child: shop.fromPrice == null
                            ? const SizedBox.shrink()
                            : Text.rich(
                                TextSpan(
                                  style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey),
                                  children: [
                                    const TextSpan(text: '20L can from '),
                                    TextSpan(text: '₹${shop.fromPrice}', style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                                    const TextSpan(text: ' / can'),
                                  ],
                                ),
                              ),
                      ),
                      if (onSubscribe != null)
                        ElevatedButton(
                          onPressed: onSubscribe,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ColorsPath.primary,
                            foregroundColor: ColorsPath.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                          ),
                          child: Text('Subscribe', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w800)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
