import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/otp_verification_sheet/otp_verification_sheet.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/auth_models.dart';
import 'package:sipup_app/data/models/user_role.dart';
import 'package:sipup_app/data/repositories/auth_repository.dart';
import 'package:sipup_app/screens/customer/cart/cart_controller.dart';

/// Login / logout shared by every role (Login, Signup screens, Accounts).
class AuthActions {
  AuthActions._();

  /// Mobile → OTP sheet → verified session saved.
  ///
  /// Sends the OTP, lets the sheet verify it with the API (wrong OTP keeps the
  /// sheet open), then stores the token. Returns null if the user closes the
  /// sheet. Throws [ApiException] if the OTP could not be sent, e.g. "Account not
  /// found" on login. Signup screens pass [isSignup] to create the account.
  static Future<AuthSession?> verifyMobile({
    required String mobile,
    required UserRole role,
    String? name,
    bool isSignup = false,
  }) async {
    final auth = AuthRepository.to;
    final request = await auth.sendOtp(mobile, role: role, isSignup: isSignup);

    AuthSession? session;
    final otp = await OtpVerificationSheet.show(
      phoneNumber: '+91 $mobile',
      length: request.length,
      resendSeconds: request.resendInSeconds,
      initialOtp: request.otp,
      onVerify: (code) async {
        try {
          session = await auth.verifyOtp(mobile: mobile, otp: code, role: role, name: name, isSignup: isSignup);
          return null;
        } on ApiException catch (e) {
          return e.message;
        }
      },
      onResend: () async => (await auth.sendOtp(mobile, role: role, isSignup: isSignup)).otp,
    );

    final verified = session;
    if (otp == null || verified == null) return null;
    await SessionService.to.start(verified);
    return verified;
  }

  /// "Earn with SipUp": open the supplier / delivery partner app with the same
  /// account (registration form if new, review status, or dashboard).
  static Future<void> switchTo(UserRole role) async {
    final label = role == UserRole.supplier ? 'Supplier' : role == UserRole.deliveryPartner ? 'Delivery Partner' : 'Customer';
    final ok = await AppDialogs.confirm(
      title: 'Continue as $label?',
      message: 'You will use the same mobile number. You can switch back to the customer app from Account any time.',
      confirmText: 'Continue',
    );
    if (!ok) return;
    try {
      final destination = await SessionService.to.switchTo(role);
      CartController.to.clear();
      Get.offAllNamed(destination.route, arguments: destination.arguments);
    } on ApiException catch (e) {
      AppSnackbar.error('Could not switch', e.message);
    }
  }

  static Future<void> logout() async {
    final confirmed = await AppDialogs.confirm(
      title: 'Logout',
      message: 'Are you sure you want to logout of SipUp?',
      confirmText: 'Logout',
      destructive: true,
    );
    if (!confirmed) return;

    final role = SessionService.to.role.value;
    await SessionService.to.logout();
    CartController.to.clear();
    Get.offAllNamed(Routes.login, arguments: role);
    AppSnackbar.info('Logged out', 'See you soon!');
  }
}
