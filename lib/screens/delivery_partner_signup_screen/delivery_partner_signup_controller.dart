import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/bank_details/bank_form.dart';
import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/core/services/media_picker_service.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/repositories/partner_repository.dart';
import 'package:sipup_app/screens/account_under_review/account_under_review_controller.dart';
import 'package:sipup_app/screens/common/auth_actions.dart';
import 'package:sipup_app/screens/login_screen/login_controller.dart';

/// Delivery partner registration in 2 steps:
/// 1. Mobile, email, home pincode (requests come for this pincode), Aadhaar (front & back).
/// 2. KYC & vehicle: selfie (bike number visible), vehicle type, number,
///    model, driving licence and vehicle photo. Then OTP → review.
class DeliveryPartnerSignUpController extends GetxController {
  static const steps = ['Basic details', 'KYC & vehicle', 'Bank details'];
  static const vehicleTypes = ['2-wheeler', '3-wheeler', '4-wheeler'];
  static const vehicleHints = ['Retail orders', 'Bulk orders', 'Big bulk orders'];

  final step = 0.obs;

  // Step 1
  final basicFormKey = GlobalKey<FormState>();
  final nameController = TextEditingController(); // as on Aadhaar
  final mobileController = TextEditingController();
  final emailController = TextEditingController();
  final pincodeController = TextEditingController();
  final frontAadhaar = Rxn<PickedMedia>();
  final backAadhaar = Rxn<PickedMedia>();

  // Step 2
  final vehicleFormKey = GlobalKey<FormState>();
  final vehicleNumberController = TextEditingController();
  final vehicleModelController = TextEditingController();
  final vehicleType = 0.obs;
  final selfie = Rxn<PickedMedia>();
  final licence = Rxn<PickedMedia>();
  final vehiclePhoto = Rxn<PickedMedia>();

  // Step 3: where SipUp sends the earnings
  final bank = BankForm();
  final isTermsAccepted = false.obs;
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    final session = SessionService.to;
    if (session.isLoggedIn && session.role.value == UserRole.deliveryPartner) {
      mobileController.text = session.customerMobile.value;
      nameController.text = session.customerName.value;
    }
  }

  // ---------------------------------------------------------------------------
  // Pickers
  // ---------------------------------------------------------------------------

  Future<void> pickAadhaar({required bool isFront}) async {
    final file = await MediaPickerService.pick(
      title: 'Aadhaar ${isFront ? 'front' : 'back'} side',
    );
    if (file != null) (isFront ? frontAadhaar : backAadhaar).value = file;
  }

  Future<void> pickSelfie() async {
    // Rear camera by default so the vehicle number plate can be in frame;
    // the user can still switch cameras in the camera UI.
    final file = await MediaPickerService.pick(
      title: 'Selfie with vehicle number',
      allowFile: false,
    );
    if (file != null) selfie.value = file;
  }

  Future<void> pickLicence() async {
    final file = await MediaPickerService.pick(title: 'Driving licence');
    if (file != null) licence.value = file;
  }

  Future<void> pickVehiclePhoto() async {
    final file = await MediaPickerService.pick(title: 'Vehicle photo', allowFile: false);
    if (file != null) vehiclePhoto.value = file;
  }

  // ---------------------------------------------------------------------------
  // Steps
  // ---------------------------------------------------------------------------

  void next() => step.value == 0 ? _toVehicle() : _toBank();

  void _toVehicle() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(basicFormKey.currentState?.validate() ?? false)) return;
    if (frontAadhaar.value == null || backAadhaar.value == null) {
      AppSnackbar.error('Aadhaar Required', 'Please upload both front and back sides of Aadhaar.');
      return;
    }
    step.value = 1;
  }

  void back() {
    if (step.value > 0) {
      step.value = step.value - 1;
    } else {
      Get.back<void>();
    }
  }

  void _toBank() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(vehicleFormKey.currentState?.validate() ?? false)) return;

    final missing = <String>[
      if (selfie.value == null) 'selfie with vehicle number',
      if (licence.value == null) 'driving licence',
      if (vehiclePhoto.value == null) 'vehicle photo',
    ];
    if (missing.isNotEmpty) {
      AppSnackbar.error('Upload required', 'Please add ${missing.join(', ')}.');
      return;
    }
    // The account is usually in the partner's own name and number.
    if (bank.accountName.text.isEmpty) bank.accountName.text = nameController.text.trim();
    if (bank.mobile.text.isEmpty) bank.mobile.text = mobileController.text.trim();
    step.value = 2;
  }

  Future<void> sendOtp() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!bank.validate()) return;
    if (!isTermsAccepted.value) {
      AppSnackbar.error(
        'Agreement Required',
        'Please accept the Terms of Service and Partner Agreement.',
      );
      return;
    }

    if (isLoading.value) return;
    isLoading.value = true;
    try {
      final mobile = mobileController.text.trim();
      if (!await _ensureLoggedIn(mobile)) return;

      final result = await PartnerRepository.to.register(PartnerRegistration(
        email: emailController.text.trim(),
        name: nameController.text.trim(),
        bankFields: bank.fields,
        bankFiles: bank.files,
        vehicleType: vehicleTypes[vehicleType.value],
        vehicleNumber: vehicleNumberController.text.trim(),
        vehicleModel: vehicleModelController.text.trim(),
        homePincode: pincodeController.text.trim(),
        aadhaarFront: _upload(frontAadhaar.value!),
        aadhaarBack: _upload(backAadhaar.value!),
        selfieWithVehicle: _upload(selfie.value!),
        licence: _upload(licence.value!),
        vehiclePhoto: _upload(vehiclePhoto.value!),
      ));

      SessionService.to.markRegistered(result.nextStep, profileId: result.partner.id);
      if (result.nextStep == 'home') {
        AppSnackbar.success('Profile approved', 'Go online to start receiving deliveries.');
        Get.offAllNamed(Routes.partnerHome);
        return;
      }
      Get.offAllNamed(
        Routes.applicationReview,
        arguments: ApplicationReviewArgs(
          partnerType: PartnerType.deliveryPartner,
          applicationId: ApplicationReviewArgs.idFor(false, result.partner.id),
          mobile: '+91 $mobile',
          email: emailController.text.trim(),
          businessName:
              '${vehicleTypes[vehicleType.value]} · ${vehicleNumberController.text.trim().toUpperCase()}',
        ),
      );
    } on ApiException catch (e) {
      AppSnackbar.error('Could not submit', e.message);
    } finally {
      isLoading.value = false;
    }
  }

  /// Verifies the mobile with OTP unless this partner is already logged in.
  Future<bool> _ensureLoggedIn(String mobile) async {
    final session = SessionService.to;
    if (session.isLoggedIn &&
        session.role.value == UserRole.deliveryPartner &&
        session.customerMobile.value == mobile) {
      return true;
    }
    final auth = await AuthActions.verifyMobile(mobile: mobile, role: UserRole.deliveryPartner, name: nameController.text.trim(), isSignup: true);
    return auth != null;
  }

  UploadFile _upload(PickedMedia media) => UploadFile(media.path, fileName: media.name);

  void showHelp() => AppDialogs.info(
        title: 'Delivery Partner Help',
        message: 'For registration assistance, please contact the SipUp Partner Desk.',
      );

  void openLogin() => LoginController.open(UserRole.deliveryPartner);

  @override
  void onClose() {
    mobileController.dispose();
    emailController.dispose();
    pincodeController.dispose();
    vehicleNumberController.dispose();
    vehicleModelController.dispose();
    nameController.dispose();
    bank.dispose();
    super.onClose();
  }
}
