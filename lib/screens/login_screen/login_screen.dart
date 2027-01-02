import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_logo/app_logo.dart';
import 'package:sipup_app/common_components/art/app_art.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/common_components/motion/motion.dart';
import 'package:sipup_app/screens/login_screen/login_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Role-based login (Customer / Supplier / Delivery Partner): picture of the
/// role on a moving water background, role picker, mobile number → OTP by SMS.
/// State lives in [LoginController].
class LoginScreen extends GetView<LoginController> {
  const LoginScreen({super.key});

  static String artOf(UserRole role) => switch (role) {
        UserRole.customer => Art.hero,
        UserRole.supplier => Art.shop,
        UserRole.deliveryPartner => Art.scooter,
      };

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: ColorsPath.background,
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const ClampingScrollPhysics(),
          child: Obx(
            () => Column(
              children: [
                SizedBox(height: (height * 0.40).clamp(270, 380).floorToDouble(), child: _hero(context)),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(18.w, 2.h, 18.w, 18.h),
                      child: Column(
                        children: [
                          _rolePicker(),
                          SizedBox(height: 14.h),
                          _form(),
                          SizedBox(height: 16.h),
                          _createAccount(),
                          SizedBox(height: 16.h),
                          _trust(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context) {
    final role = controller.role.value;
    return WaterBackdrop(
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(5.w),
                    decoration: BoxDecoration(color: ColorsPath.white, borderRadius: BorderRadius.circular(13.r)),
                    child: AppLogo(width: 34.w, height: 34.w),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      "India's #1 Drinking Water\nDelivery Platform",
                      style: TextStyle(fontSize: 11.5.sp, height: 1.35, fontWeight: FontWeight.w700, color: ColorsPath.white),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 380),
                    switchInCurve: Curves.easeOutBack,
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a.drive(CurveTween(curve: const Interval(0, 0.6))),
                      child: ScaleTransition(scale: a.drive(Tween(begin: 0.82, end: 1.0)), child: child),
                    ),
                    child: Floating(
                      key: ValueKey(role),
                      child: Padding(padding: EdgeInsets.symmetric(vertical: 8.h), child: ArtImage(artOf(role))),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rolePicker() {
    return Row(
      children: [
        for (final role in UserRole.values) ...[
          if (role != UserRole.values.first) SizedBox(width: 8.w),
          Expanded(child: _roleTab(role)),
        ],
      ],
    );
  }

  Widget _roleTab(UserRole role) {
    final selected = controller.role.value == role;
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        child: GestureDetector(
          onTap: selected
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  controller.changeRole(role);
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 4.w),
            decoration: BoxDecoration(
              color: selected ? ColorsPath.primary : ColorsPath.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: selected ? ColorsPath.primary : ColorsPath.border),
              boxShadow: [
                if (selected) BoxShadow(color: ColorsPath.primary.withValues(alpha: 0.28), blurRadius: 14, offset: const Offset(0, 6)),
              ],
            ),
            child: Column(
              children: [
                Icon(role.icon, size: 21.sp, color: selected ? ColorsPath.white : ColorsPath.primary),
                SizedBox(height: 4.h),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    role.title,
                    style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w700, color: selected ? ColorsPath.white : ColorsPath.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _form() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: ColorsPath.white,
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [BoxShadow(color: ColorsPath.primary.withValues(alpha: 0.09), blurRadius: 26, offset: const Offset(0, 10))],
      ),
      child: Form(
        key: controller.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Welcome back', style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
            SizedBox(height: 2.h),
            Text(controller.role.value.welcomeSubtitle, style: TextStyle(fontSize: 11.sp, height: 1.4, color: ColorsPath.grey)),
            SizedBox(height: 14.h),
            LabeledTextField.phone(
              label: 'Mobile Number',
              hint: '98765 43210',
              controller: controller.mobileController,
              onChanged: controller.onMobileChanged,
              textInputAction: TextInputAction.done,
              suffix: controller.isMobileValid.value ? Icon(Icons.check_circle, size: 18.sp, color: ColorsPath.statusGreen) : null,
            ),
            SizedBox(height: 14.h),
            GradientButton(text: 'Get OTP', height: 50, isLoading: controller.isLoading.value, onPressed: controller.sendOtp),
            SizedBox(height: 8.h),
            Center(
              child: Text('We will send an OTP by SMS. No password needed.', style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _createAccount() {
    return InkWell(
      onTap: controller.openSignup,
      borderRadius: BorderRadius.circular(20.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        child: Text.rich(
          TextSpan(
            style: TextStyle(fontSize: 12.sp, color: ColorsPath.textSecondary),
            children: [
              TextSpan(text: controller.createAccountPrefix),
              const TextSpan(text: 'Create account', style: TextStyle(fontWeight: FontWeight.w800, color: ColorsPath.primary)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _trust() {
    Widget item(IconData icon, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14.sp, color: ColorsPath.statusGreen),
            SizedBox(width: 4.w),
            Text(text, style: TextStyle(fontSize: 10.sp, fontWeight: FontWeight.w600, color: ColorsPath.hygieneText)),
          ],
        );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 14.w,
      runSpacing: 6.h,
      children: [
        item(Icons.verified_outlined, 'Verified shops'),
        item(Icons.lock_outline, 'Secure payments'),
        item(Icons.bolt, 'Fast delivery'),
      ],
    );
  }
}
