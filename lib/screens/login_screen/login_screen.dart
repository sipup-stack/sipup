import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/custom_footer/custom_footer.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/common_components/app_logo/app_logo.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/screens/login_screen/login_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Role-based login (Customer / Supplier / Delivery Partner).
/// OTP-only (no password). State lives in [LoginController].
class LoginScreen extends GetView<LoginController> {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorsPath.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [ColorsPath.white, ColorsPath.backgroundGradientEnd],
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 750;
              final wide = constraints.maxWidth >= 600;

              return SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? 48.w : 22.w,
                      vertical: constraints.maxHeight < 650 ? 5.h : 10.h,
                    ),
                    child: Obx(
                      () => Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _header(compact),
                          _loginForm(compact),
                          _partnerSection(compact),
                          _createAccount(compact),
                          CustomFooter(
                            compact: compact,
                            items: const [
                              FooterItemData(text: '100% HYGIENIC'),
                              FooterItemData(text: '15-MIN EXPRESS', icon: Icons.bolt),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // ======================================================
  // HEADER
  // ======================================================

  Widget _header(bool compact) {
    final role = controller.role.value;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppLogo(width: compact ? 75.w : 90.w, height: compact ? 65.h : 75.h),
        SizedBox(height: 5.h),
        Text(
          "INDIA'S #1 DRINKING WATER DELIVERY PLATFORM",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 9.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: ColorsPath.textPrimary,
          ),
        ),
        SizedBox(height: 7.h),
        Text(
          'Welcome back',
          style: TextStyle(
            fontSize: compact ? 23.sp : 26.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: ColorsPath.textPrimary,
          ),
        ),
        SizedBox(height: 5.h),
        Text(
          role.welcomeSubtitle,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.sp, height: 1.35, color: ColorsPath.grey),
        ),
        SizedBox(height: 8.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
          decoration: BoxDecoration(
            color: ColorsPath.pillBackground,
            borderRadius: BorderRadius.circular(30.r),
            border: Border.all(color: ColorsPath.pillBorder),
          ),
          child: Text(
            '${role.title.toUpperCase()} ACCOUNT',
            style: TextStyle(
              color: ColorsPath.primary,
              fontSize: 9.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
            ),
          ),
        ),
      ],
    );
  }

  // ======================================================
  // LOGIN FORM
  // ======================================================

  Widget _loginForm(bool compact) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 13.w : 16.w),
      decoration: BoxDecoration(
        color: ColorsPath.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: ColorsPath.border.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: ColorsPath.primary.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Form(
        key: controller.formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LabeledTextField.phone(
              label: 'Mobile Number',
              hint: '98765 43210',
              controller: controller.mobileController,
              onChanged: controller.onMobileChanged,
              textInputAction: TextInputAction.done,
              labelTrailing: const StatusBadge(
                'OTP login',
                icon: Icons.verified_user_outlined,
              ),
              suffix: controller.isMobileValid.value
                  ? Icon(Icons.check_circle, size: 18.sp, color: ColorsPath.statusGreen)
                  : null,
            ),
            SizedBox(height: 6.h),
            Text(
              'We will send a 4-digit OTP to this number. No password needed.',
              style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey),
            ),
            SizedBox(height: compact ? 12.h : 16.h),
            GradientButton(
              text: 'Send OTP',
              height: compact ? 47 : 50,
              borderRadius: 13,
              isLoading: controller.isLoading.value,
              onPressed: controller.sendOtp,
            ),
          ],
        ),
      ),
    );
  }

  // ======================================================
  // ROLE SWITCH
  // ======================================================

  Widget _partnerSection(bool compact) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Expanded(child: Divider(color: ColorsPath.border, thickness: 1)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 9.w),
              child: Text(
                controller.accountHeading,
                style: TextStyle(
                  fontSize: compact ? 9.sp : 10.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                  color: ColorsPath.textPrimary,
                ),
              ),
            ),
            const Expanded(child: Divider(color: ColorsPath.border, thickness: 1)),
          ],
        ),
        SizedBox(height: compact ? 8.h : 11.h),
        for (final role in controller.otherRoles)
          Padding(
            padding: EdgeInsets.only(bottom: compact ? 7.h : 9.h),
            child: _roleCard(role, compact),
          ),
      ],
    );
  }

  Widget _roleCard(UserRole role, bool compact) {
    return Material(
      color: ColorsPath.white,
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        onTap: () => controller.changeRole(role),
        borderRadius: BorderRadius.circular(14.r),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: compact ? 7.h : 9.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: ColorsPath.border),
          ),
          child: Row(
            children: [
              Container(
                height: compact ? 36.w : 40.w,
                width: compact ? 36.w : 40.w,
                decoration: BoxDecoration(
                  color: ColorsPath.primary.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(role.icon, size: 20.sp, color: ColorsPath.primary),
              ),
              SizedBox(width: 11.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Login as ${role.title}',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w800,
                        color: ColorsPath.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      role.cardSubtitle,
                      style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 21.sp, color: ColorsPath.primary),
            ],
          ),
        ),
      ),
    );
  }

  // ======================================================
  // CREATE ACCOUNT
  // ======================================================

  Widget _createAccount(bool compact) {
    return GestureDetector(
      onTap: controller.openSignup,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: compact ? 7.h : 9.h),
        decoration: BoxDecoration(
          color: ColorsPath.pillBackground,
          borderRadius: BorderRadius.circular(30.r),
          border: Border.all(color: ColorsPath.pillBorder),
        ),
        child: RichText(
          text: TextSpan(
            style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey),
            children: [
              TextSpan(text: controller.createAccountPrefix),
              const TextSpan(
                text: 'Create account',
                style: TextStyle(fontWeight: FontWeight.w800, color: ColorsPath.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
