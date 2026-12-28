import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/user_role.dart';
import 'package:sipup_app/screens/common/auth_actions.dart';

/// Optional customer profile (name + verified mobile). Ordering never needs it.
class CustomerSignUpController extends GetxController {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final mobileController = TextEditingController();

  final isTermsAccepted = false.obs;
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    final session = SessionService.to;
    nameController.text = session.customerName.value;
    mobileController.text = session.customerMobile.value;
  }

  // Bug fix: the original submit button had an empty onPressed.
  Future<void> sendOtp() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(formKey.currentState?.validate() ?? false)) return;

    if (!isTermsAccepted.value) {
      AppSnackbar.error('Terms & Conditions', 'Please accept Terms & Conditions to continue.');
      return;
    }

    if (isLoading.value) return;
    isLoading.value = true;
    try {
      final name = nameController.text.trim();
      final session = await AuthActions.verifyMobile(
        mobile: mobileController.text.trim(),
        role: UserRole.customer,
        name: name,
        isSignup: true,
      );
      if (session == null) return;

      // Existing account with another name → keep what the user just typed.
      if (name.isNotEmpty && session.user.name != name) {
        try {
          await SessionService.to.updateName(name);
        } on ApiException catch (_) {
          // Name can be changed later from Account; login already worked.
        }
      }
      AppSnackbar.success('Welcome to SipUp!', 'Your account is ready.');
      Get.offAllNamed(Routes.customerShell);
    } on ApiException catch (e) {
      AppSnackbar.error('Could not continue', e.message);
    } finally {
      isLoading.value = false;
    }
  }

  void goToLogin() => Get.back<void>();

  @override
  void onClose() {
    nameController.dispose();
    mobileController.dispose();
    super.onClose();
  }
}
