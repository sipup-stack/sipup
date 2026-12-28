import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/core/services/push_service.dart';
import 'package:sipup_app/core/services/realtime_service.dart';
import 'package:sipup_app/core/storage/local_storage_service.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/auth_models.dart';
import 'package:sipup_app/data/models/delivery_address.dart';
import 'package:sipup_app/data/models/user_role.dart';
import 'package:sipup_app/data/repositories/account_repository.dart';
import 'package:sipup_app/data/repositories/auth_repository.dart';
import 'package:sipup_app/data/repositories/order_repository.dart';
import 'package:sipup_app/data/repositories/partner_repository.dart';
import 'package:sipup_app/data/repositories/subscription_repository.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';
import 'package:sipup_app/data/repositories/user_repository.dart';
import 'package:sipup_app/screens/account_under_review/account_under_review_controller.dart';

/// Where to go after login / app start.
class AppDestination {
  final String route;
  final Object? arguments;

  const AppDestination(this.route, [this.arguments]);
}

/// Logged-in user: role, profile, saved addresses and the auth lifecycle
/// (login, restore on app start, logout, expired token).
///
/// Token and ids live in [LocalStorageService]; this class keeps the
/// reactive copy the screens read.
class SessionService extends GetxService {
  static SessionService get to => Get.find<SessionService>();

  SessionService({
    required LocalStorageService storage,
    required ApiProvider api,
    required RealtimeService realtime,
  })  : _storage = storage,
        _api = api,
        _realtime = realtime;

  final LocalStorageService _storage;
  final ApiProvider _api;
  final RealtimeService _realtime;

  final role = Rxn<UserRole>();
  final user = Rxn<AppUser>();
  final profileStatus = Rxn<ProfileStatus>();
  final customerName = ''.obs;
  final customerMobile = ''.obs;

  final addresses = <DeliveryAddress>[].obs;
  final selectedAddressIndex = 0.obs;

  /// True while [restore] runs: splash handles navigation itself.
  bool _restoring = false;

  bool get isLoggedIn => role.value != null && (_storage.token?.isNotEmpty ?? false);
  bool get hasMobile => customerMobile.value.isNotEmpty;
  String? get userId => user.value?.id ?? _storage.userId;

  /// Selected delivery address, or [DeliveryAddress.empty] before one is added.
  DeliveryAddress get selectedAddress {
    if (addresses.isEmpty) return DeliveryAddress.empty;
    final index = selectedAddressIndex.value.clamp(0, addresses.length - 1);
    return addresses[index];
  }

  @override
  void onInit() {
    super.onInit();
    _api.onUnauthorized = _onUnauthorized;
  }

  // ---------------------------------------------------------------------------
  // Login / restore
  // ---------------------------------------------------------------------------

  /// Saves the token and user after OTP verification.
  Future<void> start(AuthSession session) async {
    await _storage.saveSession(
      token: session.token,
      userId: session.user.id,
      role: session.role.apiName,
      mobile: session.user.mobile,
      name: session.user.name,
    );
    _apply(session);
    _realtime.connect(session.token);
    _registerPush();
  }

  /// Push token for this account + role (no-op without Firebase keys).
  void _registerPush() {
    if (Get.isRegistered<PushService>()) PushService.to.registerDevice();
  }

  /// On app start: restores the saved session and refreshes it from the API.
  /// Returns where the app should open.
  Future<AppDestination> restore() async {
    if (!_storage.hasSession) return const AppDestination(Routes.login);

    final savedRole = UserRoleInfo.fromApi(_storage.role);
    if (savedRole == null) {
      await _storage.clearSession();
      return const AppDestination(Routes.login);
    }
    role.value = savedRole;
    customerMobile.value = _storage.mobile ?? '';
    customerName.value = _storage.name ?? '';

    _restoring = true;
    try {
      final session = await AuthRepository.to.me(_storage.token!);
      _apply(session);
    } on ApiException catch (e) {
      // Expired / revoked token → fresh login. Offline → keep the saved session.
      if (e.isUnauthorized || e.type == ApiErrorType.forbidden || e.type == ApiErrorType.notFound) {
        await _clearLocal();
        return const AppDestination(Routes.login);
      }
    } finally {
      _restoring = false;
    }
    _realtime.connect(_storage.token!);
    _registerPush();
    return destinationFor(savedRole, profileStatus.value);
  }

  void _apply(AuthSession session) {
    role.value = session.role;
    user.value = session.user;
    profileStatus.value = session.profile;
    customerMobile.value = session.user.mobile;
    customerName.value = session.user.name;
    _setAddresses(session.user.addresses);
  }

  /// Role home, signup form or application status screen.
  AppDestination destinationFor(UserRole role, ProfileStatus? status) {
    final next = status?.nextStep ?? NextStep.home;
    if (role == UserRole.customer || next == NextStep.home) return AppDestination(role.homeRoute);
    if (next == NextStep.register) return AppDestination(role.signupRoute);
    return AppDestination(
      Routes.applicationReview,
      ApplicationReviewArgs(
        partnerType: role == UserRole.supplier ? PartnerType.supplier : PartnerType.deliveryPartner,
        mobile: '+91 ${customerMobile.value}',
        name: customerName.value,
        status: status?.verificationStatus ?? 'pending',
        applicationId: ApplicationReviewArgs.idFor(role == UserRole.supplier, status?.profileId),
      ),
    );
  }

  /// Partner registration finished → update the cached status.
  void markRegistered(String nextStep, {String? profileId}) {
    profileStatus.value = ProfileStatus(
      registered: true,
      profileId: profileId,
      nextStep: ProfileStatus.parseNextStep(nextStep),
      verificationStatus: nextStep == 'home' ? 'approved' : 'pending',
    );
  }

  // ---------------------------------------------------------------------------
  // Profile & addresses
  // ---------------------------------------------------------------------------

  Future<void> updateName(String name) async {
    final updated = await UserRepository.to.updateProfile(name: name);
    user.value = updated;
    customerName.value = updated.name;
    await _storage.saveName(updated.name);
  }

  Future<void> loadAddresses() async {
    _setAddresses(await UserRepository.to.addresses());
  }

  void _setAddresses(List<DeliveryAddress> list) {
    addresses.assignAll(list);
    final savedId = _storage.selectedAddressId;
    var index = list.indexWhere((a) => a.id == savedId);
    if (index == -1) index = list.indexWhere((a) => a.isDefault);
    selectedAddressIndex.value = index == -1 ? 0 : index;
  }

  // ---------------------------------------------------------------------------
  // Delivery area (pincode based – no GPS, no maps)
  // ---------------------------------------------------------------------------

  /// Pincode typed on Home ("Check another pincode" / no saved address yet).
  late final browsePincode = _storage.browsePincode.obs;

  /// True when the customer typed a pincode to look at instead of the selected address.
  final usePincodeOnly = false.obs;

  static final _pincodeRe = RegExp(r'^[1-9]\d{5}$');
  static bool isValidPincode(String p) => _pincodeRe.hasMatch(p.trim());

  /// The pincode shops are listed for: typed pincode, else the selected address's pincode.
  String get activePincode {
    final typed = browsePincode.value;
    final a = selectedAddress;
    final fromAddress = !a.isEmpty && isValidPincode(a.pincode) ? a.pincode : '';
    if (usePincodeOnly.value && isValidPincode(typed)) return typed;
    if (fromAddress.isNotEmpty) return fromAddress;
    return isValidPincode(typed) ? typed : '';
  }

  /// Browse another pincode (Home → Change → Enter pincode).
  Future<void> setBrowsePincode(String pincode) async {
    final pin = pincode.trim();
    if (!isValidPincode(pin)) return;
    browsePincode.value = pin;
    usePincodeOnly.value = true;
    await _storage.saveBrowsePincode(pin);
  }

  void selectAddress(int index) {
    if (index < 0 || index >= addresses.length) return;
    usePincodeOnly.value = false;
    selectedAddressIndex.value = index;
    _storage.saveSelectedAddressId(addresses[index].id);
  }

  /// Adds a new address on the server and selects it.
  Future<DeliveryAddress> saveAddress(DeliveryAddress address, {bool makePrimary = false}) async {
    if (address.id != null) return updateAddress(address);
    final saved = await UserRepository.to.saveAddress(address, makeDefault: makePrimary || addresses.isEmpty);
    await loadAddresses();
    final index = addresses.indexWhere((a) => a.id == saved.id);
    if (index != -1) selectAddress(index);
    return saved;
  }

  Future<DeliveryAddress> updateAddress(DeliveryAddress address) async {
    final saved = await UserRepository.to.updateAddress(address);
    await loadAddresses();
    return saved;
  }

  Future<void> setPrimaryAddress(DeliveryAddress address) async {
    if (address.id == null) return;
    _setAddresses(await UserRepository.to.setPrimary(address.id!));
    final index = addresses.indexWhere((a) => a.id == address.id);
    if (index != -1) selectAddress(index);
  }

  Future<void> deleteAddress(DeliveryAddress address) async {
    if (address.id == null) return;
    final wasSelected = selectedAddress.id == address.id;
    _setAddresses(await UserRepository.to.deleteAddress(address.id!));
    if (wasSelected && addresses.isNotEmpty) {
      final primary = addresses.indexWhere((a) => a.isDefault);
      selectAddress(primary == -1 ? 0 : primary);
    }
  }

  /// Name + email from the Edit profile screen.
  Future<void> updateProfile({required String name, String? email}) async {
    final updated = await UserRepository.to.updateProfile(name: name, email: email ?? '');
    user.value = updated;
    customerName.value = updated.name;
    await _storage.saveName(updated.name);
  }

  /// Deletes the account on the server and clears the device.
  Future<void> deleteAccount({String? reason}) async {
    await UserRepository.to.deleteAccount(reason: reason);
    await _clearLocal();
  }

  /// "Earn with SipUp": continue as supplier / delivery partner with the same
  /// account. Returns where to go (registration form, review status or dashboard).
  Future<AppDestination> switchTo(UserRole newRole) async {
    final session = await AuthRepository.to.switchRole(newRole);
    clearRoleData();
    await start(session);
    return destinationFor(session.role, session.profile);
  }

  /// Forget the cached data of the previous role (same account, other app).
  void clearRoleData() {
    if (Get.isRegistered<OrderRepository>()) OrderRepository.to.clear();
    if (Get.isRegistered<SubscriptionRepository>()) SubscriptionRepository.to.clear();
    if (Get.isRegistered<SupplierRepository>()) SupplierRepository.to.clear();
    if (Get.isRegistered<PartnerRepository>()) PartnerRepository.to.clear();
    if (Get.isRegistered<AccountRepository>()) AccountRepository.to.clear();
  }

  // ---------------------------------------------------------------------------
  // Logout
  // ---------------------------------------------------------------------------

  /// Logs out on the server (best effort) and clears everything local.
  Future<void> logout() async {
    if (Get.isRegistered<PushService>()) await PushService.to.unregisterDevice();
    await AuthRepository.to.logout();
    await _clearLocal();
  }

  Future<void> _clearLocal() async {
    await _storage.clearSession();
    _realtime.disconnect();
    role.value = null;
    user.value = null;
    profileStatus.value = null;
    customerName.value = '';
    customerMobile.value = '';
    addresses.clear();
    selectedAddressIndex.value = 0;
    clearRoleData();
  }

  /// Any API call returned 401 → session is gone, back to login once.
  Future<void> _onUnauthorized() async {
    if (_restoring || (role.value == null && !_storage.hasSession)) return;
    final lastRole = role.value;
    await _clearLocal();
    Get.offAllNamed(Routes.login, arguments: lastRole);
    AppSnackbar.error('Session expired', 'Please login again to continue.');
  }
}
