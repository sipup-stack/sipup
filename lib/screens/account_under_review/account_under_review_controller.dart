import 'package:flutter/services.dart';
import 'dart:async';

import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/data/models/account_models.dart';
import 'package:sipup_app/data/repositories/account_repository.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/data/models/user_role.dart';
import 'package:sipup_app/data/repositories/partner_repository.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';
import 'package:sipup_app/screens/common/auth_actions.dart';

enum PartnerType { supplier, deliveryPartner }

/// Route arguments for the application review screen.
class ApplicationReviewArgs {
  final PartnerType partnerType;
  final String applicationId;
  final String name;
  final String mobile;
  final String email;
  final String businessName;
  final String submittedDate;
  final String aadhaarStatus;
  final String licenseStatus;

  /// pending | rejected (approved accounts go straight to their home).
  final String status;
  final String? rejectionReason;

  /// "SUP-1A2B3C" style id from the profile's database id.
  static String idFor(bool isSupplier, String? profileId) {
    if (profileId == null || profileId.length < 6) return '';
    return '${isSupplier ? 'SUP' : 'DEL'}-${profileId.substring(profileId.length - 6).toUpperCase()}';
  }

  ApplicationReviewArgs({
    required this.partnerType,
    this.applicationId = '',
    this.name = '',
    this.mobile = '',
    this.email = '',
    this.businessName = '',
    String? submittedDate,
    this.aadhaarStatus = 'Uploaded',
    this.licenseStatus = 'Uploaded',
    this.status = 'pending',
    this.rejectionReason,
  }) : submittedDate = submittedDate ?? DateLabels.short(DateTime.now());
}

class ApplicationReviewController extends GetxController {
  late final ApplicationReviewArgs args;
  final isCheckingStatus = false.obs;

  bool get isSupplier => args.partnerType == PartnerType.supplier;
  String get partnerTitle => isSupplier ? 'Supplier' : 'Delivery Partner';
  String get portalTitle => isSupplier ? 'Supplier Portal' : 'Delivery Partner Portal';
  String get applicationTitle =>
      isSupplier ? 'Supplier Application' : 'Delivery Partner Application';
  String get activationDescription => isSupplier
      ? 'Start managing 20L can inventory & orders'
      : 'Start accepting delivery assignments';
  String get secondStepDescription => isSupplier
      ? 'Documents + local area check by City Ambassador'
      : 'Identity and document verification';

  String get displayApplicationId =>
      args.applicationId.isNotEmpty ? args.applicationId : (isSupplier ? 'SUP-NEW' : 'DEL-NEW');

  String get displayName => args.name.isNotEmpty
      ? args.name
      : (isSupplier ? 'Shop owner' : 'Delivery partner');

  String get displayMobile => args.mobile.isNotEmpty
      ? args.mobile
      : '+91 ${SessionService.to.customerMobile.value}';

  bool get isRejected => args.status == 'rejected';

  @override
  void onInit() {
    super.onInit();
    final arguments = Get.arguments;
    args = arguments is ApplicationReviewArgs
        ? arguments
        : ApplicationReviewArgs(partnerType: PartnerType.supplier);
    // Admin approved / rejected → the bell notification arrives live: re-check.
    _live = AccountRepository.to.notifications.listen((list) {
      if (list.isNotEmpty && list.first.type == 'verification' && !list.first.isRead) checkStatus(silent: true);
    });
  }

  StreamSubscription<List<AppNotification>>? _live;

  @override
  void onReady() {
    super.onReady();
    checkStatus(silent: true);
  }

  @override
  void onClose() {
    _live?.cancel();
    super.onClose();
  }

  Future<void> copyApplicationId() async {
    await Clipboard.setData(ClipboardData(text: displayApplicationId));
    AppSnackbar.success('Copied', 'Application ID copied successfully.');
  }

  Future<void> checkStatus({bool silent = false}) async {
    if (isCheckingStatus.value) return;
    isCheckingStatus.value = true;
    try {
      final (approved, status, reason) = isSupplier ? await _supplierStatus() : await _partnerStatus();
      if (approved) {
        final role = isSupplier ? UserRole.supplier : UserRole.deliveryPartner;
        SessionService.to.markRegistered('home');
        AppSnackbar.success('Approved!', 'Your $partnerTitle account is active.');
        Get.offAllNamed(role.homeRoute);
      } else if (status == 'rejected') {
        if (silent && isRejected) return;
        AppDialogs.info(
          title: 'Application not approved',
          message: '${reason ?? 'Some details need to be corrected.'}\n\nPlease edit your application and submit again.',
        );
      } else if (!silent) {
        AppSnackbar.info('Application Status', 'Your $partnerTitle application is still under review.');
      }
    } on ApiException catch (e) {
      if (!silent) AppSnackbar.error('Could not check status', e.message);
    } finally {
      isCheckingStatus.value = false;
    }
  }

  Future<(bool, String, String?)> _supplierStatus() async {
    final p = await SupplierRepository.to.profile();
    return (p.isVerified, p.verificationStatus, p.rejectionReason);
  }

  Future<(bool, String, String?)> _partnerStatus() async {
    final p = await PartnerRepository.to.fetchProfile();
    return (p.isVerified, p.verificationStatus, p.rejectionReason);
  }

  void editApplication() =>
      Get.toNamed(isSupplier ? Routes.supplierSignup : Routes.partnerSignup);

  void contactSupport() => Get.toNamed(Routes.helpSupport);

  void showHelp() => AppDialogs.info(
        title: '$partnerTitle Application Help',
        message: 'Your application is being reviewed. Verification usually takes '
            '24–48 hours. You can check your application status from this screen.',
      );

  Future<void> logout() => AuthActions.logout();
}
