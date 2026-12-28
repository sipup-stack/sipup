import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/auth_models.dart';
import 'package:sipup_app/screens/common/auth_actions.dart';
import 'package:sipup_app/core/utils/validators.dart';
import 'package:sipup_app/data/models/user_role.dart';

export 'package:sipup_app/data/models/user_role.dart';

/// OTP-only login for every role: mobile number → OTP → role home.
/// No password. Supplier / Partner without a profile go to their signup
/// form; a profile under review opens the application status screen.
///
/// Testing mode: SMS is not live, the API returns the OTP and the sheet
/// fills it in automatically.
class LoginController extends GetxController {
  final formKey = GlobalKey<FormState>();
  final mobileController = TextEditingController();

  final role = UserRole.customer.obs;
  final isMobileValid = false.obs;
  final isLoading = false.obs;

  List<UserRole> get otherRoles =>
      UserRole.values.where((r) => r != role.value).toList();

  String get accountHeading => role.value == UserRole.customer
      ? 'ARE YOU A BUSINESS OR PARTNER?'
      : 'LOGIN TO ANOTHER ACCOUNT';

  String get createAccountPrefix {
    switch (role.value) {
      case UserRole.customer:
        return 'New to SipUp? ';
      case UserRole.supplier:
        return 'New Supplier? ';
      case UserRole.deliveryPartner:
        return 'New Delivery Partner? ';
    }
  }

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is UserRole) role.value = args;
    // Remember the last number on this phone.
    final lastMobile = SessionService.to.customerMobile.value;
    if (lastMobile.isNotEmpty) {
      mobileController.text = lastMobile;
      onMobileChanged(lastMobile);
    }
  }

  /// Opens login for [role]. If a login screen is already in the stack we go
  /// back to it (avoids two LoginScreens sharing one controller).
  static void open(UserRole role) {
    if (Get.isRegistered<LoginController>()) {
      Get.until((route) => route.settings.name == Routes.login);
      Get.find<LoginController>().changeRole(role);
    } else {
      Get.toNamed(Routes.login, arguments: role);
    }
  }

  void changeRole(UserRole newRole) {
    if (role.value == newRole) return;
    FocusManager.instance.primaryFocus?.unfocus();
    role.value = newRole;
    mobileController.clear();
    isMobileValid.value = false;
  }

  void onMobileChanged(String value) =>
      isMobileValid.value = Validators.isValidMobile(value);

  Future<void> sendOtp() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(formKey.currentState?.validate() ?? false)) return;

    if (isLoading.value) return;
    final mobile = mobileController.text.trim();
    isLoading.value = true;
    AuthSession? session;
    var notRegistered = false;
    try {
      session = await AuthActions.verifyMobile(mobile: mobile, role: role.value);
    } on ApiException catch (e) {
      notRegistered = e.statusCode == 404;
      if (!notRegistered) AppSnackbar.error('Could not send OTP', e.message);
    } finally {
      isLoading.value = false;
    }
    if (notRegistered) {
      final signUp = await AppDialogs.confirm(
        title: 'Account not found',
        message: '+91 $mobile is not registered as ${role.value.title}. Please sign up first.',
        confirmText: 'Sign up',
      );
      if (signUp) openSignup();
      return;
    }
    if (session != null) _onAuthenticated(session);
  }

  void openSignup() => Get.toNamed(role.value.signupRoute);

  void _onAuthenticated(AuthSession session) {
    final destination = SessionService.to.destinationFor(session.role, session.profile);
    if (session.profile.nextStep == NextStep.register) {
      AppSnackbar.info('Complete your registration', 'Add your details to start as ${session.role.title}.');
    } else {
      AppSnackbar.success('Welcome!', 'Logged in as ${session.role.title}.');
    }
    Get.offAllNamed(destination.route, arguments: destination.arguments);
  }

  @override
  void onClose() {
    mobileController.dispose();
    super.onClose();
  }
}
