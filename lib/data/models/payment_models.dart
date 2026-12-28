import 'package:sipup_app/core/utils/json_utils.dart';
import 'package:sipup_app/data/models/customer_order.dart';
import 'package:sipup_app/data/models/subscription.dart';

enum PaymentResult { success, failed, pending }

/// SipUp's UPI ID that customers pay to (UPI app payment).
class UpiPayee {
  final String vpa;
  final String name;

  const UpiPayee({required this.vpa, this.name = 'SipUp'});
}

/// Gateway order created by the API (`payment` in order / subscription / plan responses).
/// The app opens the payment gateway with [gatewayOrderId].
class PaymentOrder {
  final String gatewayOrderId;
  final int amount;
  final int amountInPaise;
  final String currency;

  /// Set only for `paymentMethod: upi_app`.
  final UpiPayee? upi;

  const PaymentOrder({
    required this.gatewayOrderId,
    required this.amount,
    this.amountInPaise = 0,
    this.currency = 'INR',
    this.upi,
  });

  factory PaymentOrder.fromJson(dynamic json) {
    final j = Json.map(json);
    final amount = Json.integer(j['amount']);
    final upi = Json.map(j['upi']);
    final vpa = Json.string(upi['payeeVpa']);
    return PaymentOrder(
      gatewayOrderId: Json.string(j['gatewayOrderId']),
      amount: amount,
      amountInPaise: Json.integer(j['amountInPaise'], amount * 100),
      currency: Json.string(j['currency'], 'INR'),
      upi: vpa.isEmpty ? null : UpiPayee(vpa: vpa, name: Json.string(upi['payeeName'], 'SipUp')),
    );
  }
}

/// What the gateway SDK returns to the app (Razorpay later; mock for now).
class GatewayResponse {
  final PaymentResult result;
  final String? paymentId;
  final String? signature;

  const GatewayResponse(this.result, {this.paymentId, this.signature});
}

/// `POST /payments/verify` and `GET /payments/:gatewayOrderId` → data.
class PaymentVerification {
  final PaymentResult result;
  final String gatewayOrderId;
  final int amount;
  final String purpose;

  /// Reason from SipUp when a UPI app payment was rejected.
  final String note;
  final CustomerOrder? order;
  final ActiveSubscription? subscription;

  const PaymentVerification({
    required this.result,
    required this.gatewayOrderId,
    required this.amount,
    required this.purpose,
    this.note = '',
    this.order,
    this.subscription,
  });

  factory PaymentVerification.fromJson(dynamic json) {
    final j = Json.map(json);
    return PaymentVerification(
      result: Json.enumByName(PaymentResult.values, j['result'], PaymentResult.pending),
      gatewayOrderId: Json.string(j['gatewayOrderId']),
      amount: Json.integer(j['amount']),
      purpose: Json.string(j['purpose']),
      note: Json.string(j['note']),
      order: j['order'] == null ? null : CustomerOrder.fromJson(j['order']),
      subscription: j['subscription'] == null ? null : ActiveSubscription.fromJson(j['subscription']),
    );
  }
}

/// Order created with a pending payment (`POST /orders`, `/orders/bulk`, `/orders/:id/pay`).
class OrderCheckout {
  final CustomerOrder order;
  final PaymentOrder payment;

  const OrderCheckout({required this.order, required this.payment});

  factory OrderCheckout.fromJson(dynamic json) {
    final j = Json.map(json);
    return OrderCheckout(
      order: CustomerOrder.fromJson(j['order']),
      payment: PaymentOrder.fromJson(j['payment']),
    );
  }
}

/// `POST /subscriptions` → subscription + pending payment.
class SubscriptionCheckout {
  final ActiveSubscription subscription;
  final PaymentOrder payment;

  const SubscriptionCheckout({required this.subscription, required this.payment});

  factory SubscriptionCheckout.fromJson(dynamic json) {
    final j = Json.map(json);
    return SubscriptionCheckout(
      subscription: ActiveSubscription.fromJson(j['subscription']),
      payment: PaymentOrder.fromJson(j['payment']),
    );
  }
}
