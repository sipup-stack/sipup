import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/key_value_row/key_value_row.dart';
import 'package:sipup_app/common_components/motion/motion.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/services/payment_service.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/screens/customer/payment/payment_flow.dart';
import 'package:sipup_app/screens/customer/payment/payment_status_controller.dart';
import 'package:sipup_app/screens/customer/shell/customer_shell_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Payment Success / Failed / Pending (Figma: Payment Status).
class PaymentStatusScreen extends GetView<PaymentStatusController> {
  const PaymentStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Prevent going "back" into a paid checkout form.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) CustomerShellController.openTab(0);
      },
      child: Scaffold(
        backgroundColor: ColorsPath.background,
        body: SafeArea(
          child: Obx(() {
            final status = controller.result.value;
            final info = controller.successInfo.value;
            final busy = controller.isBusy.value;

            return Stack(children: [
              SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20.w, 40.h, 20.w, 24.h),
              child: Column(
                children: [
                  PopIn(key: ValueKey(status), child: _statusIcon(status, busy)),
                  SizedBox(height: 18.h),
                  Text(
                    _title(status, info, busy),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w800,
                      color: ColorsPath.textPrimary,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    _subtitle(status, info, busy),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.sp, color: ColorsPath.grey, height: 1.4),
                  ),
                  SizedBox(height: 22.h),
                  AppCard(
                    child: Column(
                      children: [
                        KeyValueRow('Amount', controller.args.amount.rupee),
                        KeyValueRow('Payment mode', _upi ? 'UPI app' : 'Online (UPI / Card)'),
                        if (info != null) KeyValueRow('Reference', info.reference),
                        KeyValueRow(
                          'Status',
                          status == PaymentResult.success
                              ? 'Paid'
                              : status == PaymentResult.failed
                                  ? 'Failed'
                                  : 'Awaiting confirmation',
                          valueColor: _color(status),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 14.h),
                  if (status == PaymentResult.failed)
                    InfoNote(
                      _upi
                          ? 'SipUp could not find this payment. ${controller.note.value} Open My Orders to send the correct UTR.'
                          : 'Money deducted? It will be auto-refunded to your account in 3–5 working days.',
                      tone: BadgeTone.warning,
                    ),
                  if (status == PaymentResult.pending)
                    InfoNote(
                      _upi
                          ? 'Please do not pay again. SipUp is matching your UTR and will notify you. Your order is in My Orders.'
                          : 'Please do not pay again. Your bank is confirming this payment.',
                      tone: BadgeTone.warning,
                    ),
                  SizedBox(height: 24.h),
                  ..._actions(status, info, busy),
                ],
              ),
            ),
              if (status == PaymentResult.success) const Positioned.fill(child: Confetti()),
            ]);
          }),
        ),
      ),
    );
  }

  bool get _upi => controller.args.upiReview;

  List<Widget> _actions(PaymentResult status, PaymentSuccessInfo? info, bool busy) {
    final home = TextButton(
      onPressed: () => CustomerShellController.openTab(0),
      child: const Text('Back to Home'),
    );

    switch (status) {
      case PaymentResult.success:
        return [
          GradientButton(
            text: info?.primaryLabel ?? 'Continue',
            isLoading: busy || info == null,
            onPressed: info?.onPrimary,
          ),
          SizedBox(height: 6.h),
          home,
        ];
      case PaymentResult.failed:
        return [
          if (_upi)
            GradientButton(text: 'Go to My Orders', onPressed: () => CustomerShellController.openTab(CustomerShellController.ordersTab))
          else
            GradientButton(text: 'Try Again', icon: Icons.refresh, onPressed: controller.tryAgain),
          SizedBox(height: 6.h),
          home,
        ];
      case PaymentResult.pending:
        return [
          GradientButton(
            text: 'Check Status',
            icon: Icons.refresh,
            isLoading: busy,
            onPressed: controller.checkStatus,
          ),
          SizedBox(height: 6.h),
          home,
        ];
    }
  }

  Color _color(PaymentResult status) {
    switch (status) {
      case PaymentResult.success:
        return ColorsPath.statusGreen;
      case PaymentResult.failed:
        return ColorsPath.error;
      case PaymentResult.pending:
        return ColorsPath.warning;
    }
  }

  Widget _statusIcon(PaymentResult status, bool busy) {
    final color = _color(status);
    final icon = status == PaymentResult.success
        ? Icons.check_rounded
        : status == PaymentResult.failed
            ? Icons.close_rounded
            : Icons.schedule_rounded;

    return Container(
      height: 96.w,
      width: 96.w,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Container(
        height: 66.w,
        width: 66.w,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: busy && status == PaymentResult.success
            ? const Padding(
                padding: EdgeInsets.all(18),
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              )
            : Icon(icon, color: ColorsPath.white, size: 36.sp),
      ),
    );
  }

  String _title(PaymentResult status, PaymentSuccessInfo? info, bool busy) {
    switch (status) {
      case PaymentResult.success:
        return info?.title ?? 'Payment Successful';
      case PaymentResult.failed:
        return 'Payment Failed';
      case PaymentResult.pending:
        return _upi ? 'Checking Your Payment' : 'Confirming Your Payment';
    }
  }

  String _subtitle(PaymentResult status, PaymentSuccessInfo? info, bool busy) {
    switch (status) {
      case PaymentResult.success:
        return info?.message ?? 'Confirming your order…';
      case PaymentResult.failed:
        return 'Your order is not placed yet.';
      case PaymentResult.pending:
        return _upi ? 'Your order is placed as soon as SipUp confirms the UTR.' : 'This may take a few moments.';
    }
  }
}
