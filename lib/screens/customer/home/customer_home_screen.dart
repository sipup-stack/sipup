import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/expandable_text/expandable_text.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_logo/app_logo.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/banner_carousel/banner_carousel.dart';
import 'package:sipup_app/common_components/notification_bell/notification_bell.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/common_components/water_art/water_art.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/customer_order.dart';
import 'package:sipup_app/screens/customer/address/address_flow.dart';
import 'package:sipup_app/screens/customer/cart/cart_sheet.dart';
import 'package:sipup_app/screens/customer/home/customer_home_controller.dart';
import 'package:sipup_app/screens/customer/widgets/address_picker_sheet.dart';
import 'package:sipup_app/screens/customer/widgets/pincode_sheet.dart';
import 'package:sipup_app/screens/customer/widgets/order_actions.dart';
import 'package:sipup_app/screens/customer/widgets/product_tile.dart';
import 'package:sipup_app/screens/customer/widgets/shop_card.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Customer Home: location + serviceability, banners, brands (with 20L Can),
/// ready-to-cart products and nearby 20L subscription shops.
class CustomerHomeScreen extends GetView<CustomerHomeController> {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AppScaffold(
        header: _header(),
        onRefresh: controller.refreshAll,
        floating: const CartSummaryBar(),
        children: [
          _locationStrip(),
          if (controller.state.value == ViewState.success)
            ..._content()
          else
            StateView(
              state: controller.state.value,
              onRetry: controller.load,
              errorMessage: controller.errorMessage.value,
              builder: (_) => const SizedBox.shrink(),
            ),
          SizedBox(height: 70.h),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // App bar: logo, deliver-to (tap → address sheet), bell
  // ---------------------------------------------------------------------------

  Widget _header() {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 4.h),
      child: Row(
        children: [
          AppLogo(width: 38.w, height: 38.w),
          SizedBox(width: 10.w),
          Expanded(
            child: InkWell(
              onTap: AddressPickerSheet.show,
              borderRadius: BorderRadius.circular(10.r),
              child: Obx(() {
                SessionService.to.selectedAddressIndex.value; // rebuild on change
                SessionService.to.addresses.length;
                SessionService.to.usePincodeOnly.value;
                SessionService.to.browsePincode.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 15.sp, color: ColorsPath.primary),
                        SizedBox(width: 2.w),
                        Flexible(
                          child: Text(
                            controller.locationTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary),
                          ),
                        ),
                        Icon(Icons.keyboard_arrow_down, size: 18.sp, color: ColorsPath.textPrimary),
                      ],
                    ),
                    Text(
                      controller.locationLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey),
                    ),
                  ],
                );
              }),
            ),
          ),
          const NotificationBell(),
        ],
      ),
    );
  }

  /// "Do shops deliver to this pincode?" for the selected address / typed pincode.
  Widget _locationStrip() {
    final s = controller.serviceability.value;
    final ok = s.serviceable;
    final color = s.isUnknown ? ColorsPath.primary : ok ? ColorsPath.statusGreen : ColorsPath.warning;
    return AppCard(
      padding: EdgeInsets.zero,
      borderColor: color.withValues(alpha: 0.4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20.r),
        child: Row(
          children: [
            // Small round icon (the old mini map box is gone).
            Padding(
              padding: EdgeInsets.only(left: 12.w),
              child: CircleAvatar(
                radius: 20.r,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(Icons.location_on_outlined, color: color, size: 22.sp),
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          s.isUnknown ? Icons.pin_drop_outlined : ok ? Icons.check_circle : Icons.info_outline,
                          size: 15.sp,
                          color: color,
                        ),
                        SizedBox(width: 5.w),
                        Expanded(
                          child: Text(
                            SessionService.to.activePincode.isEmpty && s.isUnknown
                                ? 'Enter your pincode'
                                : s.isUnknown
                                    ? 'Checking service…'
                                    : ok
                                        ? 'SipUp delivers to ${controller.loadedPincode.value.isEmpty ? 'you' : controller.loadedPincode.value}!'
                                        : 'Not available here yet',
                            style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 3.h),
                    ExpandableText(s.message, lines: 2, style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.textSecondary)),
                    if (controller.demoLocation.value) ...[
                      SizedBox(height: 4.h),
                      Text('Demo: no shop for this pincode yet, showing all shops',
                          style: TextStyle(fontSize: 9.5.sp, color: ColorsPath.warningText, fontWeight: FontWeight.w700)),
                    ],
                    SizedBox(height: 4.h),
                    Row(
                      children: [
                        _miniAction(Icons.pin_drop_outlined, 'Pincode', PincodeSheet.show),
                        SizedBox(width: 10.w),
                        _miniAction(Icons.edit_location_alt_outlined, 'Change address', AddressPickerSheet.show),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniAction(IconData icon, String label, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 2.h),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 13.sp, color: ColorsPath.primary),
            SizedBox(width: 3.w),
            Text(label, style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary)),
          ]),
        ),
      );

  // ---------------------------------------------------------------------------
  // Content
  // ---------------------------------------------------------------------------

  List<Widget> _content() {
    final active = controller.activeOrder;
    final last = controller.lastDelivered;
    final noAddress = SessionService.to.addresses.isEmpty;

    return [
      _searchBox(),
      if (active != null) _activeOrderStrip(active),
      if (controller.banners.isNotEmpty) BannerCarousel(banners: controller.banners, onTap: controller.openBanner),
      if (noAddress) _addAddressCard(),
      if (controller.brands.isNotEmpty) ...[
        SectionTitle('Shop by brand', actionText: 'See all', onAction: controller.openCatalog),
        BrandChipsRow(brands: controller.brands, onTap: (b) => controller.openCatalog(brand: b.name)),
      ],
      SectionTitle(
        'Ready to add',
        subtitle: 'From verified shops that deliver to you',
        actionText: 'View all',
        onAction: controller.openCatalog,
      ),
      if (controller.products.isEmpty)
        MessageView(
          icon: Icons.water_drop_outlined,
          title: 'No water nearby yet',
          message: controller.serviceability.value.message.isEmpty
              ? 'We are adding shops in your area. Please check back soon.'
              : controller.serviceability.value.message,
          actionText: 'Change pincode',
          onAction: AddressPickerSheet.show,
        )
      else
        ProductGrid(products: controller.products),
      if (last != null) ...[
        const SectionTitle('Order again'),
        _orderAgain(last),
      ],
      SectionTitle(
        '20L can subscription near you',
        subtitle: 'Monthly plans from local shops',
        actionText: 'Explore',
        onAction: controller.openSubscription,
      ),
      if (controller.suppliers.isEmpty)
        _subscriptionBanner()
      else
        SizedBox(
          height: 186.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: controller.suppliers.length,
            separatorBuilder: (_, _) => SizedBox(width: 10.w),
            itemBuilder: (_, i) => ShopMiniCard(shop: controller.suppliers[i]),
          ),
        ),
    ];
  }

  Widget _searchBox() {
    return InkWell(
      onTap: controller.openCatalog,
      borderRadius: BorderRadius.circular(30.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: ColorsPath.white,
          borderRadius: BorderRadius.circular(30.r),
          border: Border.all(color: ColorsPath.border),
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: ColorsPath.grey, size: 20.sp),
            SizedBox(width: 10.w),
            Text('Search water, brand or shop', style: TextStyle(fontSize: 12.sp, color: ColorsPath.hintText)),
          ],
        ),
      ),
    );
  }

  Widget _addAddressCard() {
    return AppCard(
      color: ColorsPath.pillBackground,
      borderColor: ColorsPath.pillBorder,
      shadow: false,
      onTap: AddressFlow.addNew,
      child: Row(
        children: [
          Icon(Icons.add_location_alt_outlined, color: ColorsPath.primary, size: 26.sp),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Add your delivery address', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                Text('Just enter your pincode and full address', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.textSecondary)),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: ColorsPath.primary, size: 22.sp),
        ],
      ),
    );
  }

  Widget _activeOrderStrip(CustomerOrder order) {
    return AppCard(
      padding: EdgeInsets.all(12.w),
      onTap: () => OrderActions.track(order),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 9.w,
                width: 9.w,
                decoration: const BoxDecoration(color: ColorsPath.statusGreen, shape: BoxShape.circle),
              ),
              SizedBox(width: 9.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Order #${order.id}',
                        style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: ColorsPath.textPrimary)),
                    Text('${order.status.label} · tap to see the status',
                        style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
                  ],
                ),
              ),
              const StatusBadge('Track', icon: Icons.near_me),
            ],
          ),
          SizedBox(height: 10.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(10.r),
            child: LinearProgressIndicator(
              value: switch (order.status) {
                OrderStatus.confirmed => 0.35,
                OrderStatus.packed => 0.5,
                OrderStatus.pickedUp => 0.65,
                OrderStatus.onTheWay => 0.85,
                _ => 0.15,
              },
              minHeight: 5.h,
              backgroundColor: ColorsPath.progressTrack,
            ),
          ),
        ],
      ),
    );
  }

  Widget _orderAgain(CustomerOrder order) {
    return AppCard(
      onTap: () => OrderActions.track(order),
      padding: EdgeInsets.all(12.w),
      child: Row(
        children: [
          Container(
            height: 44.w,
            width: 44.w,
            decoration: BoxDecoration(color: ColorsPath.pillBackground, borderRadius: BorderRadius.circular(12.r)),
            alignment: Alignment.center,
            child: WaterBottleArt(height: 32.w),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.itemsSummary, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w600, color: ColorsPath.textPrimary)),
                Text(order.amount.rupee, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () => OrderActions.reorder(order),
            style: OutlinedButton.styleFrom(
              foregroundColor: ColorsPath.primary,
              side: const BorderSide(color: ColorsPath.primary),
              shape: const StadiumBorder(),
              padding: EdgeInsets.symmetric(horizontal: 14.w),
            ),
            child: Text('Reorder', style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _subscriptionBanner() {
    return AppCard(
      color: ColorsPath.pillBackground,
      borderColor: ColorsPath.pillBorder,
      shadow: false,
      onTap: controller.openSubscription,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Need water every day?', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                SizedBox(height: 4.h),
                Text('20L can subscription from local shops. Refundable can deposit applies.',
                    style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.hygieneText, height: 1.4)),
                SizedBox(height: 10.h),
                const StatusBadge('Explore plans →', fontSize: 10.5),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          WaterCanArt(height: 72.h),
        ],
      ),
    );
  }
}
