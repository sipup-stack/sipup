import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/core/utils/json_utils.dart';
import 'package:sipup_app/data/models/payment_models.dart';

/// Confirms gateway payments with the API.
class PaymentRepository extends GetxService {
  static PaymentRepository get to => Get.find<PaymentRepository>();

  PaymentRepository(this._api);
  final ApiProvider _api;

  /// After the gateway returns. While the server uses the mock gateway,
  /// the result the app sends (success | failed | pending) is used.
  Future<PaymentVerification> verify({
    required String gatewayOrderId,
    required GatewayResponse response,
  }) async {
    final res = await _api.post(
      ApiEndpoints.verifyPayment,
      body: {
        'gatewayOrderId': gatewayOrderId,
        if (response.paymentId != null) 'paymentId': response.paymentId,
        if (response.signature != null) 'signature': response.signature,
        'status': response.result.name,
      },
      parser: PaymentVerification.fromJson,
    );
    return res.data;
  }

  /// SipUp's UPI ID, or null when the UPI app option is switched off on the server.
  Future<UpiPayee?> upiPayee() async {
    final res = await _api.get(ApiEndpoints.config, parser: (json) {
      final upi = Json.map(Json.map(json)['upiApp']);
      final vpa = Json.string(upi['payeeVpa']);
      return !Json.boolean(upi['enabled']) || vpa.isEmpty ? null : UpiPayee(vpa: vpa, name: Json.string(upi['payeeName'], 'SipUp'));
    });
    return res.data;
  }

  /// UPI app payment: the 12-digit UTR the customer sees after paying.
  /// Stays pending until SipUp confirms it.
  Future<PaymentVerification> submitUtr({required String gatewayOrderId, required String utr}) async {
    final res = await _api.post(
      ApiEndpoints.upiSubmit,
      body: {'gatewayOrderId': gatewayOrderId, 'utr': utr},
      parser: PaymentVerification.fromJson,
    );
    return res.data;
  }

  /// "Check status" on the pending screen.
  Future<PaymentVerification> status(String gatewayOrderId) async {
    final res = await _api.get(ApiEndpoints.paymentStatus(gatewayOrderId), parser: PaymentVerification.fromJson);
    return res.data;
  }
}
