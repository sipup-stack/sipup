import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/payment_models.dart';
import 'package:sipup_app/data/repositories/payment_repository.dart';
import 'package:sipup_app/screens/customer/payment/payment_flow.dart';

class PaymentStatusController extends GetxController {
  late final PaymentStatusArgs args;

  final result = PaymentResult.pending.obs;
  final isBusy = false.obs;
  /// Why a UPI app payment was rejected.
  final note = ''.obs;
  final successInfo = Rxn<PaymentSuccessInfo>();

  @override
  void onInit() {
    super.onInit();
    args = Get.arguments as PaymentStatusArgs;
    result.value = args.result;
    // Built by PaymentFlow before this route: no cart / order changes during build.
    successInfo.value = args.successInfo;
  }

  /// Pending screen: asks the server whether the bank confirmed.
  Future<void> checkStatus() async {
    if (isBusy.value) return;
    isBusy.value = true;
    try {
      final verification = await PaymentRepository.to.status(args.gatewayOrderId);
      if (verification.result == PaymentResult.success) {
        successInfo.value = args.onSuccess(verification);
        result.value = PaymentResult.success;
      } else {
        note.value = verification.note;
        result.value = verification.result;
        if (verification.result == PaymentResult.pending) {
          AppSnackbar.info(
            'Still checking',
            args.upiReview ? 'SipUp has not confirmed the payment yet. We will notify you.' : 'Your bank has not confirmed yet. Try again shortly.',
          );
        }
      }
    } on ApiException catch (e) {
      AppSnackbar.error('Could not check status', e.message);
    } finally {
      isBusy.value = false;
    }
  }

  /// Back to the previous form to retry payment.
  void tryAgain() => Get.back<void>();
}
