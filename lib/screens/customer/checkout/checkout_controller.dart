import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/delivery_address.dart';
import 'package:sipup_app/data/repositories/order_repository.dart';
import 'package:sipup_app/screens/customer/address/address_flow.dart';
import 'package:sipup_app/screens/customer/cart/cart_controller.dart';
import 'package:sipup_app/screens/customer/payment/payment_flow.dart';
import 'package:sipup_app/screens/customer/shell/customer_shell_controller.dart';
import 'package:sipup_app/screens/customer/widgets/address_picker_sheet.dart';
import 'package:sipup_app/screens/customer/widgets/order_actions.dart';

/// Checkout: contact number → saved delivery address → pay online (Razorpay) → SipUp confirms.
class CheckoutController extends GetxController {
  final cart = CartController.to;
  final _session = SessionService.to;
  final _orders = OrderRepository.to;

  final formKey = GlobalKey<FormState>();
  final mobileController = TextEditingController();
  final isMobileValid = false.obs;
  final isSubmitting = false.obs;
  Worker? _addressWorker;

  DeliveryAddress get address => _session.selectedAddress;

  @override
  void onInit() {
    super.onInit();
    final a = address;
    mobileController.text = a.receiverMobile.isNotEmpty ? a.receiverMobile : _session.customerMobile.value;
    isMobileValid.value = mobileController.text.length == 10;
    _addressWorker = ever(_session.selectedAddressIndex, (_) => cart.refreshQuote());
    cart.refreshQuote();
  }

  void onMobileChanged(String value) => isMobileValid.value = value.length == 10;

  Future<void> changeAddress() async {
    await AddressPickerSheet.show();
    cart.refreshQuote();
  }

  Future<void> addAddress() async {
    final saved = await AddressFlow.addNew();
    if (saved != null) cart.refreshQuote();
  }

  Future<void> editAddress() async {
    if (address.isEmpty) return addAddress();
    await AddressFlow.edit(address);
    cart.refreshQuote();
  }

  Future<void> proceedToPay() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    if (cart.isEmpty) {
      AppSnackbar.error('Cart is empty', 'Please add water to your cart.');
      return;
    }
    if (address.isEmpty) {
      AppSnackbar.error('Add delivery address', 'Please add your delivery address.');
      await addAddress();
      return;
    }
    if (!SessionService.isValidPincode(address.pincode)) {
      AppSnackbar.error('Pincode needed', 'Please add the 6-digit pincode to this address.');
      await editAddress();
      return;
    }
    if (isSubmitting.value) return;

    isSubmitting.value = true;
    try {
      final quote = await cart.refreshQuote();
      if (quote == null) {
        AppSnackbar.error('Cannot deliver right now', cart.quoteError.value);
        return;
      }
    } finally {
      isSubmitting.value = false;
    }

    final items = cart.requestItems;
    final mobile = mobileController.text.trim();
    final deliverTo = address;

    await PaymentFlow.start(
      amount: cart.toPay,
      purpose: 'Retail order',
      createOrder: (method) async {
        final checkout = await _orders.createRetail(
          items: items,
          address: deliverTo,
          mobile: mobile,
          paymentMethod: method.apiName,
        );
        return checkout.payment;
      },
      onUpiSubmitted: () {
        cart.clear();
        _orders.fetchOrders().ignore();
      },
      onSuccess: (verification) {
        cart.clear();
        final order = verification.order;
        if (order != null) _orders.upsert(order);
        return PaymentSuccessInfo(
          title: 'Order Placed!',
          message: 'SipUp is confirming your order and assigning a delivery partner. You can follow every step in My Orders.',
          reference: '#${order?.id ?? verification.gatewayOrderId}',
          primaryLabel: 'Track Order',
          onPrimary: () {
            CustomerShellController.openTab(CustomerShellController.homeTab);
            if (order != null) OrderActions.track(order);
          },
        );
      },
    );
  }

  @override
  void onClose() {
    _addressWorker?.dispose();
    mobileController.dispose();
    super.onClose();
  }
}
