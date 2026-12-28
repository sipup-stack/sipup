import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/custom_footer/custom_footer.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/common_components/terms_checkbox/terms_checkbox.dart';
import 'package:sipup_app/core/utils/validators.dart';
import 'package:sipup_app/screens/customer_signup/customer_signup_controller.dart';
import 'package:sipup_app/common_components/app_logo/app_logo.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Create Customer Account (optional – ordering works without it).
class CustomerSignUpScreen extends GetView<CustomerSignUpController> {
  const CustomerSignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorsPath.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 750;
            final wide = constraints.maxWidth >= 600;

            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 48.w : 16.w,
                    vertical: compact ? 5.h : 10.h,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          CircleIconButton(icon: Icons.arrow_back, onTap: Get.back, tooltip: 'Back'),
                          const StatusBadge(
                            '15-Min Express',
                            tone: BadgeTone.success,
                            icon: Icons.bolt,
                            fontSize: 10,
                          ),
                        ],
                      ),
                      SizedBox(height: 18.h),
                      _signupCard(compact),
                      SizedBox(height: 15.h),
                      _footer(compact),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _signupCard(bool compact) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: compact ? 22.h : 26.h),
      decoration: BoxDecoration(
        color: ColorsPath.white,
        borderRadius: BorderRadius.circular(25.r),
        boxShadow: [
          BoxShadow(
            color: ColorsPath.primary.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Form(
        key: controller.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(compact),
            SizedBox(height: 22.h),
            LabeledTextField(
              label: 'Full Name',
              hint: 'e.g. Rahul Sharma',
              controller: controller.nameController,
              icon: Icons.person_outline,
              keyboard: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              validator: Validators.minLength(
                3,
                emptyMessage: 'Please enter your full name',
                shortMessage: 'Enter a valid name',
              ),
            ),
            SizedBox(height: 16.h),
            LabeledTextField.phone(
              controller: controller.mobileController,
              textInputAction: TextInputAction.done,
            ),
            SizedBox(height: 17.h),
            Obx(
              () => TermsCheckbox(
                value: controller.isTermsAccepted.value,
                onChanged: (accepted) => controller.isTermsAccepted.value = accepted,
                spans: [
                  const TextSpan(text: 'I agree to the '),
                  TermsCheckbox.link('Terms & Conditions'),
                  const TextSpan(text: ' and '),
                  TermsCheckbox.link('Privacy Policy'),
                ],
              ),
            ),
            SizedBox(height: 22.h),
            Obx(
              () => GradientButton(
                text: 'Send OTP to Verify',
                isLoading: controller.isLoading.value,
                onPressed: controller.sendOtp,
              ),
            ),
            SizedBox(height: 20.h),
            Center(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6.w,
                children: [
                  Text(
                    'Already have an account?',
                    style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey),
                  ),
                  GestureDetector(
                    onTap: controller.goToLogin,
                    child: Text(
                      'Login',
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: ColorsPath.primary,
                        fontWeight: FontWeight.w800,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(bool compact) {
    return Column(
      children: [
        Center(
          child: Container(
            height: compact ? 76.w : 84.w,
            width: compact ? 76.w : 84.w,
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: ColorsPath.background,
              borderRadius: BorderRadius.circular(17.r),
              border: Border.all(color: ColorsPath.pillBorder),
            ),
            child: const AppLogo(width: double.infinity, height: double.infinity),
          ),
        ),
        SizedBox(height: 13.h),
        Text(
          'Create Customer Account',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: compact ? 19.sp : 21.sp,
            fontWeight: FontWeight.w800,
            color: ColorsPath.textPrimary,
          ),
        ),
        SizedBox(height: 5.h),
        // Client feedback: replaced "Pure chilled water…" copy.
        Text(
          "India's #1 Drinking Water Delivery Platform",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.sp, color: ColorsPath.grey),
        ),
      ],
    );
  }

  Widget _footer(bool compact) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: ColorsPath.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: ColorsPath.border),
      ),
      child: CustomFooter(
        compact: compact,
        spacing: 7,
        runSpacing: 7,
        textColor: ColorsPath.textPrimary,
        items: const [
          FooterItemData(text: '100% Hygienic', icon: Icons.shield, iconColor: Color(0xFF10B981)),
          FooterItemData(text: 'BIS & FSSAI', icon: Icons.verified_outlined, iconColor: Color(0xFF1976ED)),
          FooterItemData(text: 'Tamper-proof', icon: Icons.lock_outline, iconColor: Color(0xFFFFA000)),
        ],
      ),
    );
  }
}
