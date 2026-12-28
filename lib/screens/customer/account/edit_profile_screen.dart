import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/validators.dart';
import 'package:sipup_app/screens/customer/cart/cart_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Profile: update name / email, or delete the account.
class EditProfileController extends GetxController {
  final _session = SessionService.to;
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final isSaving = false.obs;
  final isDeleting = false.obs;

  @override
  void onInit() {
    super.onInit();
    name.text = _session.customerName.value;
    email.text = _session.user.value?.email ?? '';
  }

  Future<void> save() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    isSaving.value = true;
    try {
      await _session.updateProfile(name: name.text.trim(), email: email.text.trim());
      Get.back<void>();
      AppSnackbar.success('Profile updated', 'Your details are saved.');
    } on ApiException catch (e) {
      AppSnackbar.error('Could not save', e.message);
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> deleteAccount() async {
    final ok = await AppDialogs.confirm(
      title: 'Delete account?',
      message: 'Your profile, saved addresses and notifications will be deleted. '
          'Supplier / delivery partner profiles on this number will also be closed. This cannot be undone.',
      confirmText: 'Delete account',
      destructive: true,
    );
    if (!ok) return;
    isDeleting.value = true;
    try {
      await _session.deleteAccount();
      CartController.to.clear();
      Get.offAllNamed(Routes.login);
      AppSnackbar.info('Account deleted', 'We are sorry to see you go.');
    } on ApiException catch (e) {
      AppSnackbar.error('Could not delete', e.message);
    } finally {
      isDeleting.value = false;
    }
  }

  @override
  void onClose() {
    name.dispose();
    email.dispose();
    super.onClose();
  }
}

class EditProfileScreen extends GetView<EditProfileController> {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mobile = TextEditingController(text: '+91 ${SessionService.to.customerMobile.value}');
    return AppScaffold(
      header: const AppHeader(title: 'My profile'),
      bottomBar: BottomActionBar(children: [
        Obx(() => GradientButton(
              text: 'Update profile',
              icon: Icons.check_circle_outline,
              isLoading: controller.isSaving.value,
              onPressed: controller.isSaving.value ? null : controller.save,
            )),
      ]),
      children: [
        Form(
          key: controller.formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LabeledTextField(
                label: 'Full name',
                hint: 'Your name',
                controller: controller.name,
                icon: Icons.person_outline,
                textCapitalization: TextCapitalization.words,
                validator: Validators.minLength(2, emptyMessage: 'Enter your full name', shortMessage: 'Name is too short'),
              ),
              SizedBox(height: 14.h),
              LabeledTextField(
                label: 'Email',
                hint: 'you@example.com',
                controller: controller.email,
                icon: Icons.mail_outline,
                keyboard: TextInputType.emailAddress,
                isRequired: false,
                isOptional: true,
                validator: Validators.optionalEmail,
              ),
              SizedBox(height: 14.h),
              LabeledTextField(
                label: 'Mobile number',
                hint: '',
                controller: mobile,
                icon: Icons.phone_iphone,
                readOnly: true,
                labelTrailing: const StatusBadge('Verified', tone: BadgeTone.success, icon: Icons.verified),
              ),
              SizedBox(height: 6.h),
              Text('Your mobile number is your login and cannot be changed.', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
            ],
          ),
        ),
        SizedBox(height: 10.h),
        const InfoNote('Deleting your account removes your profile and saved addresses. Invoices of past orders are kept as required by law.',
            title: 'Delete account', tone: BadgeTone.error),
        Obx(() => OutlinedButton.icon(
              onPressed: controller.isDeleting.value ? null : controller.deleteAccount,
              icon: controller.isDeleting.value
                  ? SizedBox(width: 16.w, height: 16.w, child: const CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.delete_forever_outlined),
              label: const Text('Delete my account'),
              style: OutlinedButton.styleFrom(
                foregroundColor: ColorsPath.error,
                side: const BorderSide(color: ColorsPath.error),
                padding: EdgeInsets.symmetric(vertical: 12.h),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30.r)),
              ),
            )),
      ],
    );
  }
}
