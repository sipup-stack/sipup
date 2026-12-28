import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/customer_order.dart';
import 'package:sipup_app/data/repositories/catalog_repository.dart';
import 'package:sipup_app/data/repositories/order_repository.dart';
import 'package:sipup_app/data/repositories/payment_repository.dart';
import 'package:sipup_app/screens/customer/cart/cart_controller.dart';
import 'package:sipup_app/screens/customer/cart/cart_sheet.dart';
import 'package:sipup_app/screens/customer/payment/payment_flow.dart';
import 'package:sipup_app/screens/customer/payment/upi_payment_screen.dart';
import 'package:sipup_app/screens/customer/shell/customer_shell_controller.dart';

/// Order actions shared by Home, My Orders and Payment success.
class OrderActions {
  OrderActions._();

  /// Order detail: status timeline, items, bill, address and delivery partner.
  static void track(CustomerOrder order) =>
      Get.toNamed(Routes.orderTracking, arguments: order);

  /// UPI app payment started earlier: pay now or send the (correct) UTR.
  static Future<void> enterUtr(CustomerOrder order) async {
    try {
      final payee = await PaymentRepository.to.upiPayee();
      if (payee == null) {
        AppSnackbar.info('UPI payment is off', 'Please contact SipUp support about order #${order.id}.');
        return;
      }
      Get.toNamed(
        Routes.upiPayment,
        arguments: UpiPaymentArgs(
          amount: order.amount,
          gatewayOrderId: order.gatewayOrderId,
          payee: payee,
          rejectedReason: order.paymentReview == 'rejected' ? order.paymentReviewNote : '',
          onSubmitted: () => OrderRepository.to.fetchOrders().ignore(),
          onSuccess: (verification) {
            final paid = verification.order;
            if (paid != null) OrderRepository.to.upsert(paid);
            return PaymentSuccessInfo(
              title: 'Order Placed!',
              message: 'SipUp received your payment and is confirming your order.',
              reference: '#${order.id}',
              primaryLabel: 'View My Orders',
              onPrimary: () => CustomerShellController.openTab(CustomerShellController.ordersTab),
            );
          },
        ),
      );
    } on ApiException catch (e) {
      AppSnackbar.error('Could not open payment', e.message);
    }
  }

  static void rate(CustomerOrder order) =>
      Get.toNamed(Routes.rateOrder, arguments: order);

  /// Adds the same retail items (by catalog SKU) to the cart and opens it.
  static Future<void> reorder(CustomerOrder order) async {
    final catalog = CatalogRepository.to;
    final cart = CartController.to;
    var added = 0;

    try {
      // Home / list items may not carry reorder items → load the full order.
      final items = order.reorderItems.isNotEmpty
          ? order.reorderItems
          : (await OrderRepository.to.fetchOrder(order.orderId)).reorderItems;
      for (final item in items) {
        final product = await catalog.productBySku(item.productId);
        if (product != null) {
          cart.addAll(product, item.quantity);
          added++;
        }
      }
    } on ApiException catch (e) {
      AppSnackbar.error('Could not reorder', e.message);
      return;
    }

    if (added == 0) {
      AppSnackbar.error('Not available', 'These items are not available near you right now.');
      return;
    }
    CartSheet.show();
  }

  /// Custom packaging: pay the quote shared by SipUp.
  static Future<void> payQuote(CustomerOrder order) => PaymentFlow.start(
        amount: order.amount,
        purpose: 'Custom packaging',
        createOrder: (method) async =>
            (await OrderRepository.to.payQuote(order.orderId, paymentMethod: method.apiName)).payment,
        onSuccess: (verification) {
          final paid = verification.order;
          if (paid != null) OrderRepository.to.upsert(paid);
          return PaymentSuccessInfo(
            title: 'Packaging Confirmed!',
            message: 'Production starts now. We will share the delivery date on WhatsApp.',
            reference: '#${paid?.id ?? order.id}',
            primaryLabel: 'View My Orders',
            onPrimary: () => CustomerShellController.openTab(CustomerShellController.ordersTab),
          );
        },
      );
}
