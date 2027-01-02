import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/common_components/expandable_text/expandable_text.dart';
import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/quantity_stepper/quantity_stepper.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/screens/customer/cart/cart_controller.dart';
import 'package:sipup_app/screens/customer/widgets/product_tile.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// "Your Cart" bottom sheet (Figma: Cart Sheet).
class CartSheet extends StatelessWidget {
  const CartSheet({super.key});

  static Future<void> show() {
    return Get.bottomSheet<void>(
      const CartSheet(),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = CartController.to;
    final session = SessionService.to;

    return Container(
      constraints: BoxConstraints(maxHeight: Get.height * 0.85),
      decoration: BoxDecoration(
        color: ColorsPath.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
      ),
      child: SafeArea(
        top: false,
        child: Obx(() {
          if (cart.isEmpty) {
            return MessageView(
              art: Art.hero,
              icon: Icons.shopping_bag_outlined,
              title: 'Your cart is empty',
              message: 'Add water bottles to place an order.',
              actionText: 'Browse Water',
              onAction: () {
                Get.back();
                Get.toNamed(Routes.catalog);
              },
            );
          }

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    height: 4.h,
                    width: 40.w,
                    decoration: BoxDecoration(
                      color: ColorsPath.lightGrey,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Text(
                      'Your Cart',
                      style: TextStyle(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w800,
                        color: ColorsPath.textPrimary,
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      '${cart.itemCount} item${cart.itemCount == 1 ? '' : 's'}',
                      style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: Get.back,
                      icon: const Icon(Icons.close, color: ColorsPath.grey),
                    ),
                  ],
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    color: ColorsPath.pillBackground,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.near_me_outlined, size: 16.sp, color: ColorsPath.primary),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: ExpandableText(
                          'Delivering to ${session.selectedAddress.shortLine}',
                          style: TextStyle(fontSize: 11.sp, color: ColorsPath.primary),
                        ),
                      ),
                      const StatusBadge(
                        AppConstants.deliveryPromise,
                        tone: BadgeTone.success,
                        icon: Icons.bolt,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10.h),
                for (final line in cart.lines)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 6.h),
                    child: Row(
                      children: [
                        ProductArtBox(product: line.product, height: 52, width: 52, radius: 12),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                line.product.brand.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 8.5.sp,
                                  fontWeight: FontWeight.w800,
                                  color: ColorsPath.primary,
                                ),
                              ),
                              Text(
                                line.product.isCan
                                    ? '20L Can Refill'
                                    : 'Water ${line.product.sizeLabel}',
                                style: TextStyle(
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w700,
                                  color: ColorsPath.textPrimary,
                                ),
                              ),
                              Text(
                                line.amount.rupee,
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w800,
                                  color: ColorsPath.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        QuantityStepper(
                          value: line.quantity,
                          onIncrement: () => cart.add(line.product),
                          onDecrement: () => cart.remove(line.product),
                        ),
                      ],
                    ),
                  ),
                TextButton.icon(
                  onPressed: () {
                    Get.back();
                    if (Get.currentRoute != Routes.catalog) Get.toNamed(Routes.catalog);
                  },
                  style: TextButton.styleFrom(alignment: Alignment.centerLeft),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add more items'),
                ),
                SummaryCard(
                  title: 'Bill Summary',
                  rows: [
                    KeyValueRow('Item total', cart.itemTotal.rupee),
                    KeyValueRow(
                      cart.distanceLabel.isEmpty ? 'Delivery fee' : 'Delivery fee (${cart.distanceLabel})',
                      cart.deliveryFee == 0 ? 'FREE' : cart.deliveryFee.rupee,
                      valueColor: cart.deliveryFee == 0 ? ColorsPath.statusGreen : null,
                    ),
                  ],
                  total: KeyValueRow('To pay', cart.toPay.rupee, emphasize: true),
                ),
                if (cart.quoteError.value.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  InfoNote(cart.quoteError.value, tone: BadgeTone.error),
                ],
                if (cart.amountForFreeDelivery > 0) ...[
                  SizedBox(height: 10.h),
                  InfoNote(
                    'Add ${cart.amountForFreeDelivery.rupee} more for FREE delivery. '
                    'Tip: bundles like 20-bottle packs save more.',
                    tone: BadgeTone.warning,
                  ),
                ],
                SizedBox(height: 10.h),
                Text(
                  'Next: check your address and pay online.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey),
                ),
                SizedBox(height: 10.h),
                GradientButton(
                  text: 'Continue',
                  onPressed: () {
                    Get.back();
                    Get.toNamed(Routes.checkout);
                  },
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// Floating "1 item · ₹20 | View Cart" bar shown when cart has items.
class CartSummaryBar extends StatelessWidget {
  const CartSummaryBar({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = CartController.to;

    return Obx(() {
      if (cart.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: CartSheet.show,
            borderRadius: BorderRadius.circular(18.r),
            child: Ink(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [ColorsPath.primaryBlue, ColorsPath.aquaBlue],
                ),
                borderRadius: BorderRadius.circular(18.r),
                boxShadow: [
                  BoxShadow(
                    color: ColorsPath.primary.withValues(alpha: 0.3),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(Icons.shopping_bag_outlined, color: ColorsPath.white, size: 20.sp),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      '${cart.itemCount} item${cart.itemCount == 1 ? '' : 's'} · ${cart.itemTotal.rupee}',
                      style: TextStyle(
                        color: ColorsPath.white,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    'View Cart',
                    style: TextStyle(
                      color: ColorsPath.white,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Icon(Icons.arrow_forward, color: ColorsPath.white, size: 16.sp),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}
