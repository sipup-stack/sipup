import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/data/models/partner_models.dart';
import 'package:sipup_app/data/models/rating_summary.dart';

/// Documents for `POST /partners/register`.
class PartnerRegistration {
  /// Full name as on Aadhaar.
  final String name;
  final String? email;
  final String vehicleType; // "2-wheeler" | "3-wheeler" | "4-wheeler"
  final String vehicleNumber;
  final String homePincode;
  final String? vehicleModel;
  final UploadFile aadhaarFront;
  final UploadFile aadhaarBack;
  final UploadFile selfieWithVehicle;
  final UploadFile licence;
  final UploadFile vehiclePhoto;

  /// Bank fields + cancelled cheque (see BankForm).
  final Map<String, Object?> bankFields;
  final Map<String, UploadFile?> bankFiles;

  const PartnerRegistration({
    required this.vehicleType,
    required this.vehicleNumber,
    required this.homePincode,
    required this.aadhaarFront,
    required this.aadhaarBack,
    required this.selfieWithVehicle,
    required this.licence,
    required this.vehiclePhoto,
    required this.name,
    required this.bankFields,
    required this.bankFiles,
    this.email,
    this.vehicleModel,
  });
}

/// Delivery Partner panel: online status, delivery requests (accept / reject),
/// my orders, active delivery and earnings. No GPS tracking.
class PartnerRepository extends GetxService {
  static PartnerRepository get to => Get.find<PartnerRepository>();

  PartnerRepository(this._api);
  final ApiProvider _api;

  final profile = Rxn<PartnerProfile>();
  final active = Rxn<PartnerOrder>();
  /// Orders I accepted (or SipUp assigned to me), not delivered yet, oldest first.
  final assigned = <PartnerOrder>[].obs;

  /// Delivery requests ringing for me right now.
  final requests = <DeliveryRequest>[].obs;

  bool get isOnline => profile.value?.isOnline ?? false;

  Future<({PartnerProfile partner, String nextStep})> register(PartnerRegistration r) async {
    final res = await _api.multipart(
      ApiEndpoints.partnerRegister,
      fields: {
        'name': r.name,
        'email': r.email,
        'vehicleType': r.vehicleType,
        'vehicleNumber': r.vehicleNumber,
        'vehicleModel': r.vehicleModel,
        'homePincode': r.homePincode,
        ...r.bankFields,
      },
      files: {
        'aadhaarFront': r.aadhaarFront,
        'aadhaarBack': r.aadhaarBack,
        'selfieWithVehicle': r.selfieWithVehicle,
        'licence': r.licence,
        'vehiclePhoto': r.vehiclePhoto,
        ...r.bankFiles,
      },
      parser: (json) {
        final map = json as Map;
        return (
          partner: PartnerProfile.fromJson(map['partner']),
          nextStep: (map['nextStep'] ?? 'under_review').toString(),
        );
      },
    );
    return res.data;
  }

  Future<PartnerProfile> fetchProfile() async {
    final res = await _api.get(ApiEndpoints.partnerMe, parser: PartnerProfile.fromJson);
    profile.value = res.data;
    return res.data;
  }

  /// Go online / offline. Online partners of a pincode get delivery requests.
  Future<void> setOnline(bool online) async {
    await _api.patch<dynamic>(ApiEndpoints.partnerStatus, body: {'isOnline': online});
    profile.value = profile.value?.copyWith(isOnline: online);
  }

  /// Change the home pincode (requests come for orders in this pincode).
  Future<PartnerProfile> updateHomePincode(String pincode) async {
    final res = await _api.patch(ApiEndpoints.partnerMe, body: {'homePincode': pincode}, parser: PartnerProfile.fromJson);
    profile.value = res.data;
    return res.data;
  }

  Future<void> updateName(String name) async {
    final res = await _api.patch(ApiEndpoints.partnerMe, body: {'name': name}, parser: PartnerProfile.fromJson);
    profile.value = res.data;
  }

  /// My rating + reviews from customers.
  Future<RatingSummary> myRatings() async =>
      (await _api.get(ApiEndpoints.partnerRatings, parser: RatingSummary.fromJson)).data;

  /// Bank details + cancelled cheque. Empty fields keep the saved value.
  Future<void> updateBank(Map<String, Object?> fields, Map<String, UploadFile?> files) async {
    final res = await _api.multipart(ApiEndpoints.partnerMe, method: 'PATCH', fields: fields, files: files, parser: PartnerProfile.fromJson);
    profile.value = res.data;
  }

  // ---------------------------------------------------------------------------
  // Delivery requests (Ola-style popup)
  // ---------------------------------------------------------------------------

  Future<List<DeliveryRequest>> fetchRequests() async {
    final res = await _api.get(
      ApiEndpoints.partnerRequests,
      parser: (json) => (json as List? ?? []).map(DeliveryRequest.fromJson).toList(),
    );
    requests.assignAll(res.data);
    return res.data;
  }

  /// Adds / refreshes one request (socket / push) without a server call.
  void addRequest(DeliveryRequest r) {
    requests.removeWhere((e) => e.orderId == r.orderId);
    requests.insert(0, r);
  }

  void dropRequest(String orderId) => requests.removeWhere((e) => e.orderId == orderId);

  /// First to accept wins. Throws ApiException (409) when someone else was faster.
  Future<PartnerOrder> acceptRequest(String orderId) async {
    try {
      final res = await _api.post(ApiEndpoints.partnerRequestAction(orderId, 'accept'), parser: PartnerOrder.fromJson);
      assigned.removeWhere((o) => o.orderId == orderId);
      assigned.add(res.data);
      return res.data;
    } finally {
      dropRequest(orderId);
    }
  }

  Future<void> declineRequest(String orderId, {String? reason}) async {
    dropRequest(orderId);
    await _api.post<dynamic>(
      ApiEndpoints.partnerRequestAction(orderId, 'decline'),
      body: {if (reason != null && reason.isNotEmpty) 'reason': reason},
    );
  }

  Future<List<PartnerOrder>> fetchAssigned() async {
    final res = await _api.get(ApiEndpoints.partnerAssigned, parser: _list);
    assigned.assignAll(res.data);
    return res.data;
  }

  Future<PartnerOrder?> fetchActive() async {
    final res = await _api.get(
      ApiEndpoints.partnerActive,
      parser: (json) => json == null ? null : PartnerOrder.fromJson(json),
    );
    active.value = res.data;
    return res.data;
  }

  Future<PartnerOrder> pickup(PartnerOrder order) => _action(order.orderId, 'pickup');

  Future<PartnerOrder> startTrip(PartnerOrder order) => _action(order.orderId, 'on-the-way');

  /// Customer tells the 4-digit code at the door.
  Future<({PartnerOrder order, String message})> deliver(PartnerOrder order, String code) async {
    final res = await _api.post(
      ApiEndpoints.partnerOrderAction(order.orderId, 'deliver'),
      body: {'code': code},
      parser: PartnerOrder.fromJson,
    );
    active.value = null;
    assigned.removeWhere((o) => o.orderId == order.orderId);
    return (order: res.data, message: res.message);
  }

  Future<List<PartnerOrder>> history() async =>
      (await _api.get(ApiEndpoints.partnerHistory, parser: _list)).data;

  Future<PartnerEarnings> earnings() async =>
      (await _api.get(ApiEndpoints.partnerEarnings, parser: PartnerEarnings.fromJson)).data;

  Future<PartnerOrder> _action(String orderId, String action) async {
    final res = await _api.post(ApiEndpoints.partnerOrderAction(orderId, action), parser: PartnerOrder.fromJson);
    active.value = res.data;
    return res.data;
  }

  static List<PartnerOrder> _list(dynamic json) => (json as List? ?? []).map(PartnerOrder.fromJson).toList();

  void clear() {
    profile.value = null;
    active.value = null;
    assigned.clear();
    requests.clear();
  }
}
