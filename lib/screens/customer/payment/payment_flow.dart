import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/payment_service.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/payment_models.dart';
import 'package:sipup_app/data/repositories/payment_repository.dart';
import 'package:sipup_app/screens/customer/payment/upi_payment_screen.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

export 'package:sipup_app/core/services/payment_service.dart';
export 'package:sipup_app/data/models/payment_models.dart';

/// What the success screen shows after the order is created.
class PaymentSuccessInfo {
  final String title;
  final String message;
  final String reference;
  final String primaryLabel;
  final VoidCallback onPrimary;

  const PaymentSuccessInfo({
    required this.title,
    required this.message,
    required this.reference,
    required this.primaryLabel,
    required this.onPrimary,
  });
}

/// Arguments for the payment status route.
class PaymentStatusArgs {
  final PaymentResult result;
  final int amount;
  final String gatewayOrderId;

  /// Builds the success screen from the server's confirmation.
  final PaymentSuccessInfo Function(PaymentVerification verification) onSuccess;

  /// Server confirmation when the payment already succeeded.
  final PaymentVerification? verification;

  /// Already built by [PaymentFlow] (so cart / orders are updated before the
  /// status screen is built, never during its build).
  final PaymentSuccessInfo? successInfo;

  /// UPI app payment: SipUp checks the UTR (not a bank / gateway).
  final bool upiReview;

  const PaymentStatusArgs({
    required this.result,
    required this.amount,
    required this.gatewayOrderId,
    required this.onSuccess,
    this.verification,
    this.successInfo,
    this.upiReview = false,
  });
}

/// Shared payment flow used by Retail, Bulk, Subscription and Custom quotes:
///
/// 1. Choose method (online only).
/// 2. [createOrder] asks the API to create the order + gateway order.
/// 3. Gateway checkout ([PaymentService]).
/// 4. API verifies the payment → status screen (success / failed / pending).
class PaymentFlow {
  PaymentFlow._();

  static Future<void> start({
    required int amount,
    required String purpose,
    required Future<PaymentOrder> Function(PaymentMethod method) createOrder,
    required PaymentSuccessInfo Function(PaymentVerification verification) onSuccess,
    // UPI app + UTR option (orders only): called after the customer sends the UTR.
    VoidCallback? onUpiSubmitted,
  }) async {
    final upiApp = onUpiSubmitted != null && await _upiAppEnabled();
    final method = await PaymentMethodSheet.show(amount: amount, upiApp: upiApp);
    if (method == null) return;

    Get.dialog<void>(const _ProcessingDialog(), barrierDismissible: false);

    PaymentOrder? paymentOrder;
    PaymentVerification? verification;
    var result = PaymentResult.failed;
    try {
      paymentOrder = await createOrder(method);
      final payee = paymentOrder.upi;
      if (method == PaymentMethod.upiApp && payee != null) {
        _closeDialog();
        Get.toNamed(
          Routes.upiPayment,
          arguments: UpiPaymentArgs(
            amount: paymentOrder.amount == 0 ? amount : paymentOrder.amount,
            gatewayOrderId: paymentOrder.gatewayOrderId,
            payee: payee,
            onSubmitted: onUpiSubmitted,
            onSuccess: onSuccess,
          ),
        );
        return;
      }
      final gateway = await PaymentService.to.open(order: paymentOrder, method: method, purpose: purpose);
      verification = await PaymentRepository.to.verify(
        gatewayOrderId: paymentOrder.gatewayOrderId,
        response: gateway,
      );
      result = verification.result;
    } catch (error) {
      final e = ApiException.from(error);
      _closeDialog();
      // Order could not be created (e.g. item out of stock) → stay on the form.
      if (paymentOrder == null) {
        AppSnackbar.error('Could not place order', e.message);
        return;
      }
      // Payment started but confirmation failed → let the user re-check.
      result = PaymentResult.pending;
    }
    _closeDialog();

    // Side effects of success (clear cart, add the order to My Orders, …) run
    // here, before the next screen is built.
    PaymentSuccessInfo? successInfo;
    if (result == PaymentResult.success && verification != null) {
      successInfo = onSuccess(verification);
    }
    // Let the dialog close and the cart bar rebuild before pushing the route.
    await Future<void>.delayed(Duration.zero);

    Get.toNamed(
      Routes.paymentStatus,
      arguments: PaymentStatusArgs(
        result: result,
        amount: paymentOrder.amount == 0 ? amount : paymentOrder.amount,
        gatewayOrderId: paymentOrder.gatewayOrderId,
        onSuccess: onSuccess,
        verification: verification,
        successInfo: successInfo,
      ),
    );
  }

  /// The option is only shown when the server has a UPI ID. No answer = hide it.
  static Future<bool> _upiAppEnabled() async {
    try {
      return await PaymentRepository.to.upiPayee() != null;
    } catch (_) {
      return false;
    }
  }

  static void _closeDialog() {
    if (Get.isDialogOpen ?? false) Get.back<void>();
  }
}

class _ProcessingDialog extends StatelessWidget {
  const _ProcessingDialog();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: ColorsPath.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(strokeWidth: 2.5),
              SizedBox(height: 16.h),
              Text(
                'Processing payment…',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: ColorsPath.textPrimary,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                'Please do not close the app',
                style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Online-only payment method picker (no COD – client requirement).
class PaymentMethodSheet extends StatefulWidget {
  final int amount;
  final bool upiApp;

  const PaymentMethodSheet({super.key, required this.amount, this.upiApp = false});

  static Future<PaymentMethod?> show({required int amount, bool upiApp = false}) {
    return Get.bottomSheet<PaymentMethod>(
      PaymentMethodSheet(amount: amount, upiApp: upiApp),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  State<PaymentMethodSheet> createState() => _PaymentMethodSheetState();
}

// Local, purely visual selection state – no business logic, so a small
// StatefulWidget is simpler than a controller here.
class _PaymentMethodSheetState extends State<PaymentMethodSheet> {
  PaymentMethod _selected = PaymentMethod.upi;

  IconData _icon(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.upi:
        return Icons.qr_code_2;
      case PaymentMethod.card:
        return Icons.credit_card;
      case PaymentMethod.netBanking:
        return Icons.account_balance_outlined;
      case PaymentMethod.upiApp:
        return Icons.phone_android;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ColorsPath.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 14.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Pay ${widget.amount.rupee}',
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w800,
                  color: ColorsPath.textPrimary,
                ),
              ),
              Text(
                'Secure online payment · UPI & online only, no cash',
                style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey),
              ),
              SizedBox(height: 14.h),
              for (final method in PaymentMethod.values.where((m) => m != PaymentMethod.upiApp || widget.upiApp))
                Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: InkWell(
                    onTap: () => setState(() => _selected = method),
                    borderRadius: BorderRadius.circular(14.r),
                    child: Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: _selected == method
                            ? ColorsPath.pillBackground
                            : ColorsPath.white,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: _selected == method
                              ? ColorsPath.primary
                              : ColorsPath.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(_icon(method), color: ColorsPath.primary, size: 22.sp),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Text(
                              method.label,
                              style: TextStyle(
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w600,
                                color: ColorsPath.textPrimary,
                              ),
                            ),
                          ),
                          Icon(
                            _selected == method
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: _selected == method
                                ? ColorsPath.primary
                                : ColorsPath.hintText,
                            size: 20.sp,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              SizedBox(height: 6.h),
              GradientButton(
                text: 'Pay ${widget.amount.rupee}',
                icon: Icons.lock_outline,
                onPressed: () => Get.back(result: _selected),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
