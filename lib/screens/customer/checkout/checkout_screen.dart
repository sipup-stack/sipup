import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/screens/customer/checkout/checkout_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// "Almost Done" guest checkout (Figma: Checkout – No Login + validation state).
class CheckoutScreen extends GetView<CheckoutController> {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = controller.cart;

    return AppScaffold(
      header: const AppHeader(
        title: 'Checkout',
        subtitle: 'Pay online with Razorpay',
        titleSize: 18,
      ),
      bottomBar: BottomActionBar(
        children: [
          Obx(
            () => GradientButton(
              text: 'Proceed to Pay ${cart.toPay.rupee}',
              onPressed: cart.isEmpty ? null : controller.proceedToPay,
            ),
          ),
          const FootnoteText('Online payment only · UPI, cards, net banking', icon: Icons.lock),
        ],
      ),
      children: [
        Form(
          key: controller.formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: AppCard(
            child: Obx(
              () => LabeledTextField.phone(
                label: 'Contact number for delivery',
                controller: controller.mobileController,
                onChanged: controller.onMobileChanged,
                suffix: controller.isMobileValid.value ? const Icon(Icons.check_circle, color: ColorsPath.statusGreen) : null,
              ),
            ),
          ),
        ),
        Obx(() {
          final a = controller.address;
          return AppCard(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.all(14.w),
                    child: a.isEmpty
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('No delivery address yet', style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                              SizedBox(height: 4.h),
                              Text('Add your full address with pincode and landmark.', style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey)),
                              SizedBox(height: 10.h),
                              OutlinedButton.icon(
                                onPressed: controller.addAddress,
                                icon: const Icon(Icons.add_location_alt_outlined),
                                label: const Text('Add address'),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Icon(Icons.location_on, color: ColorsPath.primary, size: 18.sp),
                                SizedBox(width: 4.w),
                                Expanded(child: Text('Deliver to ${a.label}', style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary))),
                                TextButton(onPressed: controller.changeAddress, child: const Text('Change')),
                              ]),
                              Text(a.fullLine, style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.textSecondary, height: 1.35)),
                              if (!SessionService.isValidPincode(a.pincode)) ...[
                                SizedBox(height: 6.h),
                                InkWell(
                                  onTap: controller.editAddress,
                                  child: Text('⚠ Pincode missing. Tap to add it', style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800, color: ColorsPath.warningText)),
                                ),
                              ],
                            ],
                          ),
                  ),
                ],
              ),
            ),
          );
        }),
        Obx(() {
          final shop = controller.cart.shopName ?? controller.cart.cartShopName;
          if (controller.cart.quoteError.value.isNotEmpty) {
            return Text(controller.cart.quoteError.value, style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.error, fontWeight: FontWeight.w600));
          }
          return shop.isEmpty
              ? const SizedBox.shrink()
              : Row(children: [
                  Icon(Icons.storefront_outlined, size: 15.sp, color: ColorsPath.grey),
                  SizedBox(width: 5.w),
                  Expanded(child: Text(controller.cart.distanceLabel.isEmpty ? 'From $shop' : 'From $shop · ${controller.cart.distanceLabel} away', style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey))),
                ]);
        }),
        Obx(
          () => SummaryCard(
            title: 'Order Summary',
            rows: [
              for (final line in cart.lines)
                KeyValueRow('${line.product.title} × ${line.quantity}', line.amount.rupee),
              KeyValueRow(
                'Delivery fee',
                cart.deliveryFee == 0 ? 'FREE' : cart.deliveryFee.rupee,
                valueColor: cart.deliveryFee == 0 ? ColorsPath.statusGreen : null,
              ),
            ],
            total: KeyValueRow('To Pay', cart.toPay.rupee, emphasize: true),
          ),
        ),
        Text(
          'By continuing, you agree to our Terms and Privacy Policy',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey),
        ),
      ],
    );
  }
}
