import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/bank_details/bank_form.dart';
import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/core/services/media_picker_service.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';
import 'package:sipup_app/screens/account_under_review/account_under_review_controller.dart';
import 'package:sipup_app/screens/common/auth_actions.dart';
import 'package:sipup_app/screens/common/legal/legal_screen.dart';
import 'package:sipup_app/screens/login_screen/login_controller.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Supplier registration in 2 sections:
/// 1. Business details: business / plant name, owner (as on Aadhaar), WhatsApp
///    (login number), email, shop address + pincode, pincodes the shop
///    delivers to (no GPS / map), Aadhaar front & back.
/// 2. Shop verification: owner selfie, shop / plant photo, shop document
///    (Gumasta / FSSAI / Nagar Nigam / other – image or PDF), 20L can
///    subscription toggle, bank details (SipUp sends earnings here) and the terms.
/// After submit the SipUp admin reviews it; the app shows the review status.
class SupplierSignUpController extends GetxController {
  static const steps = ['Business details', 'Shop verification'];
  static const shopDocumentTypes = ['Gumasta Licence', 'FSSAI Licence', 'Nagar Nigam Certificate', 'Other'];

  /// API values for [shopDocumentTypes].
  static const _shopDocumentApiTypes = ['gumasta', 'fssai', 'nagar_nigam', 'other'];

  final formKey = GlobalKey<FormState>();
  final step = 0.obs;

  // ---- Section 1: business details ----
  final businessController = TextEditingController();
  final ownerController = TextEditingController();
  final gstinController = TextEditingController(); // optional
  final mobileController = TextEditingController();
  final emailController = TextEditingController();
  final addressController = TextEditingController(); // plot no. / building / shop name
  final areaController = TextEditingController();
  final cityController = TextEditingController(text: AppConstants.defaultCity);
  final stateController = TextEditingController(text: 'Chhattisgarh');
  final pincodeController = TextEditingController();
  /// Extra pincodes the shop delivers to (the shop pincode is always included).
  final servicePincodes = <String>[].obs;
  final frontAadhaar = Rxn<PickedMedia>();
  final backAadhaar = Rxn<PickedMedia>();

  // ---- Section 2: shop verification ----
  final selfie = Rxn<PickedMedia>();
  final shopPhoto = Rxn<PickedMedia>();
  final shopDocument = Rxn<PickedMedia>();
  final shopDocumentType = RxnInt();
  final offersSubscription = false.obs;

  // ---- Bank details (section 2) ----
  final bank = BankForm();

  final isTermsAccepted = false.obs;
  final isLoading = false.obs;

  /// Logged in with OTP already → WhatsApp number = login number (locked).
  final mobileLocked = false.obs;

  @override
  void onInit() {
    super.onInit();
    final session = SessionService.to;
    if (session.isLoggedIn && session.customerMobile.value.isNotEmpty) {
      mobileController.text = session.customerMobile.value;
      mobileLocked.value = true;
      ownerController.text = session.customerName.value;
      emailController.text = session.user.value?.email ?? '';
    }
  }

  // ---------------------------------------------------------------------------
  // Pickers
  // ---------------------------------------------------------------------------

  Future<void> pickAadhaar({required bool isFront}) async {
    final file = await MediaPickerService.pick(title: 'Aadhaar ${isFront ? 'front' : 'back'} side');
    if (file != null) (isFront ? frontAadhaar : backAadhaar).value = file;
  }

  Future<void> pickSelfie() async {
    final file = await MediaPickerService.pick(title: 'Owner selfie', cameraOnly: true, frontCamera: true);
    if (file != null) selfie.value = file;
  }

  Future<void> pickShopPhoto() async {
    final file = await MediaPickerService.pick(title: 'Shop / plant photo with the local area', allowFile: false);
    if (file != null) shopPhoto.value = file;
  }

  Future<void> pickShopDocument() async {
    final type = shopDocumentType.value;
    if (type == null) {
      AppSnackbar.error('Select document', 'First choose which shop document you are uploading.');
      return;
    }
    final file = await MediaPickerService.pick(title: shopDocumentTypes[type]);
    if (file != null) shopDocument.value = file;
  }

  // ---------------------------------------------------------------------------
  // Steps
  // ---------------------------------------------------------------------------

  /// "Account verification" → continue to shop verification.
  void next() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(formKey.currentState?.validate() ?? false)) return;
    if (frontAadhaar.value == null || backAadhaar.value == null) {
      AppSnackbar.error('Aadhaar required', 'Please upload both front and back sides of Aadhaar.');
      return;
    }
    // The account is usually in the owner's name and WhatsApp number.
    if (bank.accountName.text.isEmpty) bank.accountName.text = ownerController.text.trim();
    if (bank.mobile.text.isEmpty) bank.mobile.text = mobileController.text.trim();
    step.value = 1;
  }

  /// Back arrow: previous section, or leave the screen on section 1.
  void back() {
    if (step.value > 0) {
      step.value = step.value - 1;
    } else {
      Get.back<void>();
    }
  }

  /// Full supplier terms in a GetX dialog (from the API, admin editable).
  Future<void> showTerms() async {
    Get.dialog<void>(
      Dialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 40.h),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        child: FutureBuilder(
          future: LegalController.fetch('supplier-terms'),
          builder: (_, snap) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: snap.connectionState != ConnectionState.done
                      ? Padding(padding: EdgeInsets.all(40.w), child: const CircularProgressIndicator())
                      : snap.data == null
                          ? Padding(
                              padding: EdgeInsets.all(20.w),
                              child: const Text('Could not load the terms. Please check your internet and try again.'),
                            )
                          : LegalBody(doc: snap.data!, shrinkWrap: true),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 14.h),
                  child: Row(
                    children: [
                      Expanded(child: TextButton(onPressed: Get.back, child: const Text('Close'))),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: ColorsPath.primary, foregroundColor: ColorsPath.white),
                          onPressed: () {
                            isTermsAccepted.value = true;
                            Get.back<void>();
                          },
                          child: const Text('I agree'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> submit() async {
    final missing = <String>[
      if (selfie.value == null) 'owner selfie',
      if (shopPhoto.value == null) 'shop / plant photo',
      if (shopDocumentType.value == null) 'shop document type',
      if (shopDocument.value == null) 'shop document',
    ];
    if (missing.isNotEmpty) {
      AppSnackbar.error('Upload required', 'Please add ${missing.join(', ')}.');
      return;
    }
    if (!bank.validate()) return;
    if (!isTermsAccepted.value) {
      AppSnackbar.error('Terms required', 'Please accept the supplier terms & conditions.');
      return;
    }
    if (isLoading.value) return;

    isLoading.value = true;
    try {
      final mobile = mobileController.text.trim();
      if (!await _ensureLoggedIn(mobile)) return;

      final result = await SupplierRepository.to.register(SupplierRegistration(
        shopName: businessController.text.trim(),
        ownerName: ownerController.text.trim(),
        whatsapp: mobile,
        email: emailController.text.trim(),
        addressLine: addressController.text.trim(),
        area: areaController.text.trim(),
        city: cityController.text.trim(),
        state: stateController.text.trim(),
        pincode: pincodeController.text.trim(),
        servicePincodes: servicePincodes.where((p) => p != pincodeController.text.trim()).toList(),
        gstin: gstinController.text.trim().toUpperCase(),
        bankFields: bank.fields,
        bankFiles: bank.files,
        aadhaarFront: _upload(frontAadhaar.value!),
        aadhaarBack: _upload(backAadhaar.value!),
        selfie: _upload(selfie.value!),
        shopPhoto: _upload(shopPhoto.value!),
        shopDocumentType: _shopDocumentApiTypes[shopDocumentType.value!],
        shopDocument: _upload(shopDocument.value!),
        offersSubscription: offersSubscription.value,
        termsAccepted: true,
      ));

      SessionService.to.markRegistered(result.nextStep, profileId: result.supplier.id);
      if (result.nextStep == 'home') {
        AppSnackbar.success('Shop approved', 'Welcome to SipUp! Start adding your products.');
        Get.offAllNamed(Routes.supplierHome);
        return;
      }
      Get.offAllNamed(
        Routes.applicationReview,
        arguments: ApplicationReviewArgs(
          partnerType: PartnerType.supplier,
          applicationId: ApplicationReviewArgs.idFor(true, result.supplier.id),
          name: ownerController.text.trim(),
          businessName: businessController.text.trim(),
          mobile: '+91 $mobile',
          email: emailController.text.trim(),
          licenseStatus: 'Uploaded (${shopDocumentTypes[shopDocumentType.value!]})',
        ),
      );
    } on ApiException catch (e) {
      AppSnackbar.error('Could not submit', e.message);
    } finally {
      isLoading.value = false;
    }
  }

  /// Verifies the mobile with OTP unless this supplier is already logged in.
  Future<bool> _ensureLoggedIn(String mobile) async {
    final session = SessionService.to;
    if (session.isLoggedIn && session.role.value == UserRole.supplier && session.customerMobile.value == mobile) {
      return true;
    }
    final auth = await AuthActions.verifyMobile(mobile: mobile, role: UserRole.supplier, name: ownerController.text.trim(), isSignup: true);
    return auth != null;
  }

  UploadFile _upload(PickedMedia media) => UploadFile(media.path, fileName: media.name);

  void callPartnerDesk() => Get.toNamed(Routes.helpSupport);

  void openSupplierLogin() => LoginController.open(UserRole.supplier);

  void openDeliveryLogin() => LoginController.open(UserRole.deliveryPartner);

  @override
  void onClose() {
    for (final c in [
      businessController,
      ownerController,
      gstinController,
      mobileController,
      emailController,
      addressController,
      areaController,
      cityController,
      stateController,
      pincodeController,
    ]) {
      c.dispose();
    }
    bank.dispose();
    super.onClose();
  }
}
