import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/repositories/payment_repository.dart';
import 'package:sipup_app/screens/customer/payment/payment_flow.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

class UpiPaymentArgs {
  final int amount;
  final String gatewayOrderId;
  final UpiPayee payee;

  /// Why SipUp rejected the last UTR (empty the first time).
  final String rejectedReason;

  /// After the UTR is sent (clear the cart, refresh My Orders).
  final VoidCallback? onSubmitted;
  final PaymentSuccessInfo Function(PaymentVerification verification) onSuccess;

  const UpiPaymentArgs({
    required this.amount,
    required this.gatewayOrderId,
    required this.payee,
    this.rejectedReason = '',
    this.onSubmitted,
    required this.onSuccess,
  });
}

/// UPI app payment: 1. pay in GPay / PhonePe / Paytm…  2. type the 12-digit UTR.
/// A UPI app cannot prove the payment to our server, so SipUp checks the UTR in
/// its bank statement and then places the order.
class UpiPaymentController extends GetxController {
  final UpiPaymentArgs args = Get.arguments as UpiPaymentArgs;

  final formKey = GlobalKey<FormState>();
  final utr = TextEditingController();
  final isSubmitting = false.obs;
  final opened = false.obs;

  Future<void> openUpiApp() async {
    var ok = false;
    try {
      ok = await launchUrl(upiUri(args), mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false; // no UPI app installed
    }
    if (ok) {
      opened.value = true;
    } else {
      AppSnackbar.info('No UPI app found', 'Copy the UPI ID and pay ${args.amount.rupee} from any UPI app.');
    }
  }

  /// `upi://pay?…` – Android shows every installed UPI app.
  static Uri upiUri(UpiPaymentArgs a) {
    String q(String v) => Uri.encodeComponent(v);
    return Uri.parse('upi://pay?pa=${a.payee.vpa}&pn=${q(a.payee.name)}&am=${a.amount.toStringAsFixed(2)}'
        '&cu=INR&tr=${q(a.gatewayOrderId)}&tn=${q('SipUp order')}');
  }

  void copyUpiId() {
    Clipboard.setData(ClipboardData(text: args.payee.vpa));
    AppSnackbar.info('Copied', args.payee.vpa);
  }

  Future<void> submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (isSubmitting.value || !(formKey.currentState?.validate() ?? false)) return;
    isSubmitting.value = true;
    try {
      final verification = await PaymentRepository.to.submitUtr(gatewayOrderId: args.gatewayOrderId, utr: utr.text.trim());
      args.onSubmitted?.call();
      final success = verification.result == PaymentResult.success ? args.onSuccess(verification) : null;
      // Let the cart bar rebuild before the next screen is built.
      await Future<void>.delayed(Duration.zero);
      Get.offNamed(
        Routes.paymentStatus,
        arguments: PaymentStatusArgs(
          result: verification.result,
          amount: args.amount,
          gatewayOrderId: args.gatewayOrderId,
          onSuccess: args.onSuccess,
          verification: verification,
          successInfo: success,
          upiReview: true,
        ),
      );
    } on ApiException catch (e) {
      AppSnackbar.error('Could not send', e.message);
    } finally {
      isSubmitting.value = false;
    }
  }

  @override
  void onClose() {
    utr.dispose();
    super.onClose();
  }
}

class UpiPaymentScreen extends GetView<UpiPaymentController> {
  const UpiPaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final a = controller.args;
    return AppScaffold(
      header: const AppHeader(title: 'Pay with UPI app'),
      bottomBar: BottomActionBar(children: [
        Obx(() => GradientButton(
              text: 'Submit UTR',
              icon: Icons.check_circle_outline,
              isLoading: controller.isSubmitting.value,
              onPressed: controller.submit,
            )),
      ]),
      children: [
        if (a.rejectedReason.isNotEmpty)
          InfoNote(a.rejectedReason, title: 'SipUp could not find this payment', tone: BadgeTone.error),
        AppCard(
          gradient: const LinearGradient(colors: [ColorsPath.primaryBlue, ColorsPath.aquaBlue]),
          borderColor: Colors.transparent,
          child: Column(
            children: [
              Text('Amount to pay', style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.white.withValues(alpha: 0.9))),
              Text(a.amount.rupee, style: TextStyle(fontSize: 32.sp, fontWeight: FontWeight.w900, color: ColorsPath.white)),
              Text('to ${a.payee.name}', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: ColorsPath.white)),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _stepTitle('1', 'Pay the exact amount'),
              SizedBox(height: 10.h),
              Obx(() => GradientButton(
                    text: controller.opened.value ? 'Open UPI app again' : 'Open UPI app',
                    icon: Icons.open_in_new,
                    onPressed: controller.openUpiApp,
                  )),
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Or pay to this UPI ID', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
                        Text(a.payee.vpa, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                      ],
                    ),
                  ),
                  TextButton.icon(onPressed: controller.copyUpiId, icon: Icon(Icons.copy, size: 15.sp), label: const Text('Copy')),
                ],
              ),
            ],
          ),
        ),
        AppCard(
          child: Form(
            key: controller.formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _stepTitle('2', 'Enter the UTR after paying'),
                SizedBox(height: 10.h),
                LabeledTextField(
                  label: 'UTR / UPI reference number',
                  hint: '12-digit number',
                  controller: controller.utr,
                  icon: Icons.tag,
                  keyboard: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(12)],
                  validator: (v) => (v ?? '').trim().length == 12 ? null : 'Enter the 12-digit UTR from your UPI app',
                ),
                SizedBox(height: 6.h),
                Text(
                  'Find it in your UPI app: open the payment, look for "UTR", "UPI Ref No." or "UPI transaction ID" (12 digits).',
                  style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey, height: 1.4),
                ),
              ],
            ),
          ),
        ),
        const InfoNote(
          'SipUp checks the payment and then places your order. If you close this screen after paying, open My Orders within 24 hours to enter the UTR.',
        ),
      ],
    );
  }

  Widget _stepTitle(String number, String title) {
    return Row(
      children: [
        CircleAvatar(
          radius: 12.r,
          backgroundColor: ColorsPath.primary,
          child: Text(number, style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
        ),
        SizedBox(width: 8.w),
        Expanded(child: Text(title, style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary))),
      ],
    );
  }
}
