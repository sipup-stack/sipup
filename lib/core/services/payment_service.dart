import 'package:get/get.dart';

import 'package:sipup_app/data/models/payment_models.dart';

export 'package:sipup_app/data/models/payment_models.dart' show PaymentResult, PaymentOrder, GatewayResponse;

/// [upiApp] = pay in any UPI app to SipUp's UPI ID and send the UTR (no gateway).
enum PaymentMethod { upi, card, netBanking, upiApp }

extension PaymentMethodLabel on PaymentMethod {
  String get label {
    switch (this) {
      case PaymentMethod.upi:
        return 'UPI (GPay, PhonePe, Paytm)';
      case PaymentMethod.card:
        return 'Debit / Credit Card';
      case PaymentMethod.netBanking:
        return 'Net Banking';
      case PaymentMethod.upiApp:
        return 'UPI app + UTR (SipUp confirms)';
    }
  }

  /// Value the API expects in `paymentMethod`.
  String get apiName => switch (this) {
        PaymentMethod.netBanking => 'netbanking',
        PaymentMethod.upiApp => 'upi_app',
        _ => name,
      };
}

/// Payment gateway wrapper. Only UPI / online – no COD (client rule).
///
/// The server creates the gateway order (`gatewayOrderId`) and verifies the
/// payment. This class only opens the gateway checkout on the phone.
///
/// MOCK for now: returns [mockResult] (the server's mock gateway accepts it).
/// When the Razorpay account is ready, open `razorpay_flutter` here with
/// `order.gatewayOrderId` and return its paymentId + signature.
class PaymentService extends GetxService {
  static PaymentService get to => Get.find<PaymentService>();

  /// Change to test the failed / pending screens during development.
  PaymentResult mockResult = PaymentResult.success;

  Future<GatewayResponse> open({
    required PaymentOrder order,
    required PaymentMethod method,
    required String purpose,
  }) async {
    await Future.delayed(const Duration(milliseconds: 900));
    return GatewayResponse(mockResult);
  }
}
