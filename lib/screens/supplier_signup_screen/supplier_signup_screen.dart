import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/choice_chips/choice_chips.dart';
import 'package:sipup_app/common_components/document_upload_card/document_upload_card.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/info_note/info_note.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/step_progress/step_progress.dart';
import 'package:sipup_app/common_components/app_logo/app_logo.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/common_components/terms_checkbox/terms_checkbox.dart';
import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/utils/validators.dart';
import 'package:sipup_app/screens/supplier_signup_screen/supplier_signup_controller.dart';
import 'package:sipup_app/common_components/bank_details/bank_details_fields.dart';
import 'package:sipup_app/screens/supplier/widgets/service_pincodes_field.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Supplier Partner Registration – 2 steps (details → shop verification).
class SupplierSignUpScreen extends GetView<SupplierSignUpController> {
  const SupplierSignUpScreen({super.key});

  static const double _fieldGap = 10;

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
          header: AppHeader(
            eyebrow: 'PARTNER ONBOARDING · STEP ${step + 1} OF 2',
            title: 'Supplier Registration',
            backgroundColor: ColorsPath.white,
            titleSize: 15,
            onBack: controller.back,
          ),
          bottomBar: BottomActionBar(
            children: [
              if (step == 0)
                GradientButton(
                  text: 'Account verification · Continue to shop verification',
                  height: 49,
                  onPressed: controller.next,
                )
              else
                GradientButton(
                  text: 'Submit verification',
                  height: 49,
                  isLoading: controller.isLoading.value,
                  onPressed: controller.submit,
                ),
              const FootnoteText(
                '100% Certified Pure Drinking Water Delivered Swiftly',
                icon: Icons.verified,
              ),
            ],
          ),
          children: [
            StepProgress(current: step, labels: SupplierSignUpController.steps),
            if (step == 0) ...[
              _introCard(),
              _registrationForm(),
              _supportCard(),
              Column(
                children: [
                  _accountLink('Existing Partner?', 'Login to Supplier Portal', controller.openSupplierLogin),
                  _accountLink(
                    'Looking to deliver water?',
                    'Login as Delivery Partner',
                    controller.openDeliveryLogin,
                  ),
                ],
              ),
            ] else
              ..._shopVerification(),
          ],
        ),
      );
    });
  }

  Widget _introCard() {
    return AppCard(
      radius: 23,
      padding: EdgeInsets.all(17.w),
      child: Row(
        children: [
          AppLogo(width: 62.w, height: 62.w),
          SizedBox(width: 13.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusBadge('SUPPLIER PARTNER', tone: BadgeTone.success, icon: Icons.verified),
                SizedBox(height: 7.h),
                Text(
                  'Register as Water Supplier',
                  style: TextStyle(
                    color: ColorsPath.textPrimary,
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                SizedBox(height: 5.h),
                Text(
                  'Get orders from customers within 1–2 km. 1st month FREE, '
                  'then ₹${AppConstants.supplierMonthlyPlan}/month.',
                  style: TextStyle(color: ColorsPath.hygieneText, fontSize: 11.sp, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _registrationForm() {
    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Business details'),
          SizedBox(height: _fieldGap.h),
          LabeledTextField(
            label: 'Business / Plant name',
            hint: 'e.g. Shree Ganesh Water Supply',
            controller: controller.businessController,
            icon: Icons.storefront_outlined,
            textCapitalization: TextCapitalization.words,
            validator: Validators.requiredField('Enter your business or plant name'),
          ),
          SizedBox(height: _fieldGap.h),
          LabeledTextField(
            label: 'Owner full name (as on Aadhaar)',
            hint: 'Full name exactly as on Aadhaar card',
            controller: controller.ownerController,
            icon: Icons.person_outline,
            textCapitalization: TextCapitalization.words,
            validator: Validators.fullName,
          ),
          SizedBox(height: _fieldGap.h),
          LabeledTextField(
            label: 'GSTIN',
            hint: '15-character GST number, if you have one',
            controller: controller.gstinController,
            icon: Icons.receipt_outlined,
            isRequired: false,
            isOptional: true,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [LengthLimitingTextInputFormatter(15), UpperCaseFormatter()],
            validator: Validators.optionalGstin,
          ),
          SizedBox(height: _fieldGap.h),
          Obx(() => LabeledTextField(
                label: 'Owner WhatsApp number',
                hint: 'Same number used for OTP',
                controller: controller.mobileController,
                prefix: const PhonePrefix(leadingIcon: Icons.chat_outlined),
                keyboard: TextInputType.phone,
                readOnly: controller.mobileLocked.value,
                labelTrailing: controller.mobileLocked.value ? const StatusBadge('OTP verified', tone: BadgeTone.success) : null,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                validator: Validators.mobile,
              )),
          SizedBox(height: _fieldGap.h),
          LabeledTextField(
            label: 'Business / Owner email',
            hint: 'name@business.com',
            controller: controller.emailController,
            icon: Icons.mail_outline,
            keyboard: TextInputType.emailAddress,
            validator: (v) => (v ?? '').trim().isEmpty ? 'Enter an email address' : Validators.optionalEmail(v),
          ),
          SizedBox(height: 18.h),
          const SectionTitle('Business / plant address'),
          SizedBox(height: _fieldGap.h),
          LabeledTextField(
            label: 'Plot no. / Building / Shop name',
            hint: 'e.g. Shop 4, Sai Complex',
            controller: controller.addressController,
            icon: Icons.home_work_outlined,
            textCapitalization: TextCapitalization.words,
            validator: Validators.requiredField('Enter plot no., building or shop name'),
          ),
          SizedBox(height: _fieldGap.h),
          LabeledTextField(
            label: 'Area / Locality',
            hint: 'e.g. Shankar Nagar',
            controller: controller.areaController,
            icon: Icons.map_outlined,
            textCapitalization: TextCapitalization.words,
            validator: Validators.requiredField('Enter area / locality'),
          ),
          SizedBox(height: _fieldGap.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LabeledTextField(
                  label: 'City',
                  hint: 'Raipur',
                  controller: controller.cityController,
                  textCapitalization: TextCapitalization.words,
                  validator: Validators.requiredField('Enter city'),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: LabeledTextField(
                  label: 'State',
                  hint: 'Chhattisgarh',
                  controller: controller.stateController,
                  textCapitalization: TextCapitalization.words,
                  validator: Validators.requiredField('Enter state'),
                ),
              ),
            ],
          ),
          SizedBox(height: _fieldGap.h),
          LabeledTextField(
            label: 'Pincode',
            hint: '6-digit pincode',
            controller: controller.pincodeController,
            icon: Icons.pin_drop_outlined,
            keyboard: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            validator: Validators.pincode,
          ),
          SizedBox(height: 14.h),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller.pincodeController,
            builder: (_, value, _) => ServicePincodesField(
              pincodes: controller.servicePincodes,
              ownPincode: value.text.trim().length == 6 ? value.text.trim() : '',
            ),
          ),
          SizedBox(height: 18.h),
          const SectionTitle('Owner Aadhaar verification', subtitle: 'Front and back, all 4 corners visible'),
          SizedBox(height: _fieldGap.h),
          Obx(() => Row(
                children: [
                  Expanded(
                    child: DocumentUploadCard(
                      title: 'Aadhaar front',
                      file: controller.frontAadhaar.value,
                      onTap: () => controller.pickAadhaar(isFront: true),
                      height: 120,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: DocumentUploadCard(
                      title: 'Aadhaar back',
                      file: controller.backAadhaar.value,
                      onTap: () => controller.pickAadhaar(isFront: false),
                      height: 120,
                    ),
                  ),
                ],
              )),
        ],
      ),
    );
  }

  List<Widget> _shopVerification() {
    return [
      const SectionTitle('Shop verification', subtitle: 'Helps us confirm your shop is real'),
      Obx(() => Row(
            children: [
              Expanded(
                child: DocumentUploadCard(
                  title: 'Owner selfie',
                  hint: 'Live photo, face clearly visible',
                  icon: Icons.face_retouching_natural,
                  file: controller.selfie.value,
                  onTap: controller.pickSelfie,
                  height: 130,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: DocumentUploadCard(
                  title: 'Shop / plant photo',
                  hint: 'Show the shop with the local area',
                  icon: Icons.storefront_outlined,
                  file: controller.shopPhoto.value,
                  onTap: controller.pickShopPhoto,
                  height: 130,
                ),
              ),
            ],
          )),
      const SectionTitle('Shop document', subtitle: 'Choose one. FSSAI is optional – any one document is fine.'),
      Obx(() => ChipGroup(
            options: SupplierSignUpController.shopDocumentTypes,
            isSelected: (i) => controller.shopDocumentType.value == i,
            onTap: (i) {
              controller.shopDocumentType.value = i;
              controller.shopDocument.value = null;
            },
          )),
      Obx(() => DocumentUploadCard(
            title: controller.shopDocumentType.value == null
                ? 'Select a document type above'
                : 'Upload ${SupplierSignUpController.shopDocumentTypes[controller.shopDocumentType.value!]}',
            hint: 'Photo or PDF, max ${AppConstants.maxUploadMb} MB',
            icon: Icons.upload_file,
            file: controller.shopDocument.value,
            onTap: controller.pickShopDocument,
            height: 110,
          )),
      Obx(() => AppCard(
            padding: EdgeInsets.fromLTRB(14.w, 6.h, 6.w, 10.h),
            borderColor: controller.offersSubscription.value ? ColorsPath.primary : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: controller.offersSubscription.value,
                  activeTrackColor: ColorsPath.primary,
                  onChanged: (v) => controller.offersSubscription.value = v,
                  title: Text('Do you give 20L can subscriptions?',
                      style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
                  subtitle: Text('Or want to start giving them on SipUp',
                      style: TextStyle(fontSize: 11.sp, color: ColorsPath.grey)),
                ),
                if (controller.offersSubscription.value)
                  const InfoNote(
                    'Subscription cans are delivered by your own delivery staff, not by SipUp delivery partners. '
                    'You can change prices later in Account → Shop settings.',
                    tone: BadgeTone.info,
                  ),
              ],
            ),
          )),
      const SectionTitle('Bank details for payments', subtitle: 'SipUp sends your earnings to this account'),
      AppCard(child: BankDetailsFields(form: controller.bank)),
      const InfoNote(
        'Your account number is stored securely and only shown in full to the SipUp payments team.',
        tone: BadgeTone.neutral,
        icon: Icons.lock_outline,
      ),
      Obx(() => TermsCheckbox(
            value: controller.isTermsAccepted.value,
            onChanged: (v) => controller.isTermsAccepted.value = v,
            spans: [
              const TextSpan(text: 'I confirm the details are true and I accept the '),
              TextSpan(
                text: 'Supplier Terms & Conditions',
                style: const TextStyle(color: ColorsPath.primary, fontWeight: FontWeight.w800, decoration: TextDecoration.underline),
                recognizer: TapGestureRecognizer()..onTap = controller.showTerms,
              ),
            ],
          )),
      const InfoNote(
        'After you submit, the SipUp team checks your details and documents (usually 24–48 hours). '
        'You can log in any time to see the review status.',
        title: 'What happens next',
      ),
    ];
  }

  Widget _supportCard() {
    return AppCard(
      radius: 22,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
      child: Row(
        children: [
          Container(
            height: 42.w,
            width: 42.w,
            decoration: BoxDecoration(
              color: ColorsPath.waveBack,
              borderRadius: BorderRadius.circular(15.r),
            ),
            child: Icon(Icons.support_agent, color: ColorsPath.primary, size: 22.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Need onboarding assistance?',
                  style: TextStyle(color: ColorsPath.hygieneText, fontSize: 10.sp),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Call Partner Desk: ${AppConstants.partnerDeskPhone}',
                  style: TextStyle(
                    color: ColorsPath.textPrimary,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          CircleIconButton(
            icon: Icons.call_outlined,
            iconColor: ColorsPath.primary,
            size: 38,
            onTap: controller.callPartnerDesk,
            tooltip: 'Call Partner Desk',
          ),
        ],
      ),
    );
  }

  Widget _accountLink(String title, String action, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 5.h),
        child: Text.rich(
          TextSpan(
            style: TextStyle(color: ColorsPath.hygieneText, fontSize: 11.sp),
            children: [
              TextSpan(text: '$title  '),
              TextSpan(
                text: action,
                style: const TextStyle(color: ColorsPath.primary, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
