import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_logo/app_logo.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/bank_details/bank_details_fields.dart';
import 'package:sipup_app/common_components/custom_footer/custom_footer.dart';
import 'package:sipup_app/common_components/document_upload_card/document_upload_card.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/common_components/step_progress/step_progress.dart';
import 'package:sipup_app/common_components/terms_checkbox/terms_checkbox.dart';
import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/utils/validators.dart';
import 'package:sipup_app/screens/delivery_partner_signup_screen/delivery_partner_signup_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Join as Delivery Partner – 3 steps (basic details → KYC & vehicle → bank details).
class DeliveryPartnerSignUpScreen extends GetView<DeliveryPartnerSignUpController> {
  const DeliveryPartnerSignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final step = controller.step.value;

      return PopScope(
        canPop: step == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.back();
        },
        child: AppScaffold(
          header: Padding(
            padding: EdgeInsets.symmetric(horizontal: 17.w, vertical: 10.h),
            child: Row(
              children: [
                CircleIconButton(
                  icon: Icons.arrow_back,
                  onTap: controller.back,
                  bordered: false,
                  tooltip: 'Back',
                ),
                const Spacer(),
                AppLogo(width: 55.w, height: 42.h),
                const Spacer(),
                CircleIconButton(
                  icon: Icons.help_outline,
                  iconColor: ColorsPath.primary,
                  bordered: false,
                  size: 40,
                  onTap: controller.showHelp,
                  tooltip: 'Help',
                ),
              ],
            ),
          ),
          bottomBar: BottomActionBar(
            children: [
              if (step < 2)
                GradientButton(
                  text: step == 0 ? 'Continue to KYC & Vehicle' : 'Continue to Bank Details',
                  height: 52,
                  borderRadius: 16,
                  onPressed: controller.next,
                )
              else
                GradientButton(
                  text: 'Send OTP & Submit',
                  height: 52,
                  borderRadius: 16,
                  isLoading: controller.isLoading.value,
                  onPressed: controller.sendOtp,
                ),
            ],
          ),
          children: [
            _intro(),
            StepProgress(current: step, labels: DeliveryPartnerSignUpController.steps),
            if (step == 0) ...[
              _basicCard(),
              _loginLink(),
              const CustomFooter(
                items: [
                  FooterItemData(text: 'Weekly Payouts', icon: Icons.bolt),
                  FooterItemData(text: 'Accidental Cover', icon: Icons.health_and_safety_outlined),
                  FooterItemData(text: 'Flexible Shifts', icon: Icons.schedule),
                ],
              ),
            ] else if (step == 1)
              ..._kycAndVehicle()
            else
              ..._bankDetails(),
          ],
        ),
      );
    });
  }

  Widget _intro() {
    return Column(
      children: [
        const StatusBadge('Delivery Partner', icon: Icons.delivery_dining, fontSize: 12),
        SizedBox(height: 12.h),
        Text(
          'Join as Delivery Partner',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: ColorsPath.textDark,
            fontSize: 22.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        SizedBox(height: 5.h),
        Text(
          'Deliver water and earn on every verified order',
          textAlign: TextAlign.center,
          style: TextStyle(color: ColorsPath.hygieneText, fontSize: 13.sp, height: 1.4),
        ),
      ],
    );
  }

  // ===================================================================
  // STEP 1 – BASIC DETAILS + AADHAAR
  // ===================================================================

  Widget _basicCard() {
    return AppCard(
      radius: 23,
      padding: EdgeInsets.all(17.w),
      child: Form(
        key: controller.basicFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LabeledTextField(
              label: 'Full name (as on Aadhaar)',
              hint: 'First and last name, exactly as on Aadhaar',
              controller: controller.nameController,
              icon: Icons.person_outline,
              textCapitalization: TextCapitalization.words,
              validator: Validators.fullName,
            ),
            SizedBox(height: 12.h),
            LabeledTextField.phone(
              label: 'Mobile number',
              hint: '10-digit WhatsApp number',
              leadingIcon: Icons.phone_android,
              controller: controller.mobileController,
              labelTrailing: const StatusBadge('Instant OTP', icon: Icons.verified_user_outlined),
            ),
            SizedBox(height: 12.h),
            LabeledTextField(
              label: 'Email address',
              hint: 'name@example.com',
              controller: controller.emailController,
              icon: Icons.mail_outline,
              keyboard: TextInputType.emailAddress,
              isOptional: true,
              textInputAction: TextInputAction.next,
              validator: Validators.optionalEmail,
            ),
            SizedBox(height: 12.h),
            LabeledTextField(
              label: 'Home pincode',
              hint: 'e.g. 492001',
              controller: controller.pincodeController,
              icon: Icons.pin_drop_outlined,
              keyboard: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              validator: Validators.pincode,
            ),
            SizedBox(height: 4.h),
            Text(
              'You will get delivery requests for orders in this pincode.',
              style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey),
            ),
            SizedBox(height: 16.h),
            Row(
              children: [
                Text(
                  'Aadhaar Card',
                  style: TextStyle(
                    color: ColorsPath.textDark,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                const StatusBadge('MANDATORY', tone: BadgeTone.warning),
              ],
            ),
            SizedBox(height: 5.h),
            Text(
              'Click a photo or upload both sides (JPG, PNG, PDF max ${AppConstants.maxUploadMb}MB)',
              style: TextStyle(color: ColorsPath.hygieneText, fontSize: 11.sp),
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: DocumentUploadCard(
                    title: 'Aadhaar Front',
                    file: controller.frontAadhaar.value,
                    onTap: () => controller.pickAadhaar(isFront: true),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: DocumentUploadCard(
                    title: 'Aadhaar Back',
                    file: controller.backAadhaar.value,
                    onTap: () => controller.pickAadhaar(isFront: false),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            const InfoNote(
              'You can start delivering immediately after approval.',
              title: 'Verification takes 24–48 hours.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _loginLink() {
    return Center(
      child: GestureDetector(
        onTap: controller.openLogin,
        child: Text.rich(
          TextSpan(
            style: TextStyle(color: ColorsPath.hygieneText, fontSize: 13.sp),
            children: const [
              TextSpan(text: 'Already have an account?  '),
              TextSpan(
                text: 'Login',
                style: TextStyle(color: ColorsPath.primary, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===================================================================
  // STEP 2 – KYC & VEHICLE
  // ===================================================================

  List<Widget> _kycAndVehicle() {
    final type = controller.vehicleType.value;

    return [
      const SectionTitle(
        'Selfie with vehicle number',
        subtitle: 'Stand beside your vehicle – face and number plate both clearly visible',
      ),
      DocumentUploadCard(
        title: 'Take selfie with vehicle',
        hint: 'Camera or gallery · number plate must be readable',
        icon: Icons.camera_front_outlined,
        file: controller.selfie.value,
        onTap: controller.pickSelfie,
        height: 160,
      ),
      const SectionTitle('Vehicle type'),
      Row(
        children: [
          for (var i = 0; i < DeliveryPartnerSignUpController.vehicleTypes.length; i++) ...[
            Expanded(child: _vehicleTypeCard(i, i == type)),
            if (i < DeliveryPartnerSignUpController.vehicleTypes.length - 1) SizedBox(width: 8.w),
          ],
        ],
      ),
      Form(
        key: controller.vehicleFormKey,
        child: Column(
          children: [
            LabeledTextField(
              label: 'Vehicle number',
              hint: 'e.g. CG04 AB 1234',
              controller: controller.vehicleNumberController,
              icon: Icons.pin_outlined,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 ]')),
                LengthLimitingTextInputFormatter(13),
              ],
              validator: Validators.vehicleNumber,
            ),
            SizedBox(height: 12.h),
            LabeledTextField(
              label: 'Vehicle model',
              hint: type == 0 ? 'e.g. Honda Activa 6G' : 'e.g. Tata Ace Gold',
              controller: controller.vehicleModelController,
              icon: Icons.two_wheeler,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              validator: Validators.requiredField('Enter vehicle model'),
            ),
          ],
        ),
      ),
      const SectionTitle('Driving licence & vehicle photo'),
      Row(
        children: [
          Expanded(
            child: DocumentUploadCard(
              title: 'Driving Licence',
              hint: 'Front side · photo or PDF',
              icon: Icons.badge_outlined,
              file: controller.licence.value,
              onTap: controller.pickLicence,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: DocumentUploadCard(
              title: 'Vehicle Photo',
              hint: 'Full vehicle with number plate',
              icon: Icons.directions_bike_outlined,
              file: controller.vehiclePhoto.value,
              onTap: controller.pickVehiclePhoto,
            ),
          ),
        ],
      ),
    ];
  }

  // ===================================================================
  // STEP 3 – BANK DETAILS
  // ===================================================================

  List<Widget> _bankDetails() {
    return [
      const SectionTitle('Bank details for payments', subtitle: 'SipUp sends your earnings to this account'),
      AppCard(child: BankDetailsFields(form: controller.bank)),
      const InfoNote(
        'Your account number is stored securely and only shown in full to the SipUp payments team.',
        tone: BadgeTone.neutral,
        icon: Icons.lock_outline,
      ),
      TermsCheckbox(
        value: controller.isTermsAccepted.value,
        onChanged: (accepted) => controller.isTermsAccepted.value = accepted,
        spans: [
          const TextSpan(text: 'I agree to the '),
          TermsCheckbox.link('Terms of Service'),
          const TextSpan(text: ' & '),
          TermsCheckbox.link('Partner Agreement'),
          const TextSpan(text: '.'),
        ],
      ),
    ];
  }

  Widget _vehicleTypeCard(int index, bool selected) {
    const icons = [Icons.two_wheeler, Icons.electric_rickshaw, Icons.local_shipping_outlined];
    return AppCard(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 10.h),
      color: selected ? ColorsPath.pillBackground : ColorsPath.white,
      borderColor: selected ? ColorsPath.primary : null,
      borderWidth: selected ? 1.5 : 1,
      shadow: false,
      onTap: () => controller.vehicleType.value = index,
      child: Column(
        children: [
          Icon(icons[index], color: selected ? ColorsPath.primary : ColorsPath.grey, size: 24.sp),
          SizedBox(height: 4.h),
          Text(
            DeliveryPartnerSignUpController.vehicleTypes[index],
            style: TextStyle(
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w700,
              color: ColorsPath.textPrimary,
            ),
          ),
          Text(
            DeliveryPartnerSignUpController.vehicleHints[index],
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 9.sp, color: ColorsPath.grey),
          ),
        ],
      ),
    );
  }
}
