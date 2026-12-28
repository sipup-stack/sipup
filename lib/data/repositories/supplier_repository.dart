import 'dart:convert';

import 'package:get/get.dart';

import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/data/repositories/catalog_repository.dart';
import 'package:sipup_app/data/models/payment_models.dart';
import 'package:sipup_app/data/models/rating_summary.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/data/models/supplier_profile.dart';
import 'package:sipup_app/data/models/tracking_models.dart';

/// `POST /suppliers/register`: business details + shop verification (local file paths).
class SupplierRegistration {
  // ---- Business details ----
  final String shopName;
  final String ownerName;
  final String whatsapp;
  final String email;
  final String addressLine;
  final String area;
  final String city;
  final String state;
  final String pincode;
  /// Extra pincodes the shop delivers to (own pincode is added by the API).
  final List<String> servicePincodes;
  final UploadFile aadhaarFront;
  final UploadFile aadhaarBack;

  // ---- Shop verification ----
  final UploadFile selfie;
  final UploadFile shopPhoto;
  final String shopDocumentType;
  final UploadFile shopDocument;
  final bool offersSubscription;
  final bool termsAccepted;

  // ---- Optional GSTIN, bank fields + cancelled cheque (see BankForm) ----
  final String gstin;
  final Map<String, Object?> bankFields;
  final Map<String, UploadFile?> bankFiles;

  const SupplierRegistration({
    required this.shopName,
    required this.ownerName,
    required this.whatsapp,
    required this.email,
    required this.addressLine,
    required this.area,
    required this.city,
    required this.state,
    required this.pincode,
    this.servicePincodes = const [],
    required this.aadhaarFront,
    required this.aadhaarBack,
    required this.selfie,
    required this.shopPhoto,
    required this.shopDocumentType,
    required this.shopDocument,
    required this.offersSubscription,
    required this.termsAccepted,
    this.gstin = '',
    required this.bankFields,
    required this.bankFiles,
  });
}

/// Supplier panel data from the API.
///
/// Holds reactive state shared by the Dashboard, Orders, Products and Account
/// tabs, so an action on one tab updates the others.
class SupplierRepository extends GetxService {
  static SupplierRepository get to => Get.find<SupplierRepository>();

  SupplierRepository(this._api);
  final ApiProvider _api;

  /// Sizes offered in "Add product" (the API parses them, e.g. "20L Can").
  static const List<String> sizes = ['250 ml', '300 ml', '500 ml', '1 L', '2 L', '5L Jar', '20L Can'];

  // ---- Shop ----
  final shopName = ''.obs;
  final _shopArea = ''.obs;
  final isShopOpen = false.obs;
  final isVerified = false.obs;
  final plan = Rxn<SupplierPlan>();
  final promotionActiveUntil = Rxn<DateTime>();

  String get shopArea => _shopArea.value;
  DateTime get joinedOn => plan.value?.joinedOn ?? DateTime.now();
  bool get isFreeMonth => plan.value?.isFreeMonth ?? true;
  DateTime get planRenewsOn => plan.value?.renewsOn ?? DateTime.now().add(const Duration(days: 30));
  bool get isPromoted =>
      promotionActiveUntil.value != null && promotionActiveUntil.value!.isAfter(DateTime.now());

  // ---- Dashboard numbers ----
  final dashboard = Rxn<SupplierDashboard>();
  final ownerName = ''.obs;
  final todaysOrderCount = 0.obs;
  final todaysEarnings = 0.obs;
  final _inProgress = 0.obs;
  final _lowStock = 0.obs;
  final _upcomingPayout = 0.obs;

  // ---- Lists ----
  final products = <SupplierProduct>[].obs;
  final orders = <SupplierOrder>[].obs;
  final payouts = <SupplierPayout>[].obs;

  bool _loaded = false;

  List<SupplierOrder> get newOrders =>
      orders.where((o) => o.status.isNew).toList();

  int get activeCount => orders.isEmpty ? _inProgress.value : orders.where((o) => o.status.isActive).length;

  int get lowStockCount =>
      products.isEmpty ? _lowStock.value : products.where((p) => p.isActive && p.isLowStock).length;

  int get pendingPayout => _upcomingPayout.value;

  // ---------------------------------------------------------------------------
  // Registration & profile
  // ---------------------------------------------------------------------------

  Future<({SupplierProfile supplier, String nextStep})> register(SupplierRegistration r) async {
    final res = await _api.multipart(
      ApiEndpoints.supplierRegister,
      fields: {
        'shopName': r.shopName,
        'ownerName': r.ownerName,
        'whatsapp': r.whatsapp,
        'email': r.email,
        'addressLine': r.addressLine,
        'area': r.area,
        'city': r.city,
        'state': r.state,
        'pincode': r.pincode,
        'country': 'India',
        'servicePincodes': r.servicePincodes.join(','),
        if (r.gstin.isNotEmpty) 'gstin': r.gstin,
        ...r.bankFields,
        'offersSubscription': r.offersSubscription,
        'shopDocumentType': r.shopDocumentType,
        'termsAccepted': r.termsAccepted,
      },
      files: {
        'aadhaarFront': r.aadhaarFront,
        'aadhaarBack': r.aadhaarBack,
        'selfie': r.selfie,
        'shopPhoto': r.shopPhoto,
        'shopDocument': r.shopDocument,
        ...r.bankFiles,
      },
      parser: (json) {
        final map = json as Map;
        return (
          supplier: SupplierProfile.fromJson(map['supplier']),
          nextStep: (map['nextStep'] ?? 'under_review').toString(),
        );
      },
    );
    return res.data;
  }

  Future<SupplierProfile> profile() async {
    final res = await _api.get(ApiEndpoints.supplierMe, parser: SupplierProfile.fromJson);
    _applyProfile(res.data);
    return res.data;
  }

  void _applyProfile(SupplierProfile p) {
    shopName.value = p.shopName;
    _shopArea.value = p.shopArea;
    isShopOpen.value = p.isShopOpen;
    isVerified.value = p.isVerified;
    if (p.plan != null) plan.value = p.plan;
    promotionActiveUntil.value = (p.promotion?.isActive ?? false) ? p.promotion?.activeUntil : null;
  }

  // ---------------------------------------------------------------------------
  // Load (dashboard + orders + products + payouts)
  // ---------------------------------------------------------------------------

  /// Loads every tab once; pull-to-refresh passes [force].
  Future<void> load({bool force = false}) async {
    if (_loaded && !force) return;
    await Future.wait([
      loadDashboard(),
      loadOrders(),
      loadProducts(),
      loadPayouts(),
    ]);
    _loaded = true;
  }

  Future<void> loadDashboard() async {
    final res = await _api.get(ApiEndpoints.supplierDashboard, parser: SupplierDashboard.fromJson);
    final d = res.data;
    dashboard.value = d;
    ownerName.value = d.ownerName;
    shopName.value = d.shopName;
    _shopArea.value = d.shopArea;
    isShopOpen.value = d.isShopOpen;
    isVerified.value = d.isVerified;
    plan.value = d.plan;
    todaysOrderCount.value = d.todayOrders;
    todaysEarnings.value = d.todayEarnings;
    _inProgress.value = d.inProgress;
    _lowStock.value = d.lowStockItems;
    _upcomingPayout.value = d.upcomingPayout;
  }

  final orderCounts = (newCount: 0, activeCount: 0, doneCount: 0).obs;

  Future<void> loadOrders() async {
    final res = await _api.get(ApiEndpoints.supplierOrders, parser: SupplierOrderList.fromJson);
    orders.assignAll(res.data.orders);
    orderCounts.value = (newCount: res.data.newCount, activeCount: res.data.activeCount, doneCount: res.data.doneCount);
  }

  Future<void> loadProducts() async {
    final res = await _api.get(
      ApiEndpoints.supplierProducts,
      parser: (json) => (json as List? ?? []).map(SupplierProduct.fromJson).toList(),
    );
    products.assignAll(res.data);
  }

  Future<void> loadPayouts() async {
    final res = await _api.get(ApiEndpoints.supplierPayouts, parser: SupplierPayoutList.fromJson);
    payouts.assignAll(res.data.payouts);
    _upcomingPayout.value = res.data.upcoming;
  }

  // ---------------------------------------------------------------------------
  // Shop
  // ---------------------------------------------------------------------------

  Future<void> setShopOpen(bool open) async {
    final previous = isShopOpen.value;
    isShopOpen.value = open; // optimistic
    try {
      await _api.patch<dynamic>(ApiEndpoints.supplierShopStatus, body: {'isOpen': open});
    } catch (_) {
      isShopOpen.value = previous;
      rethrow;
    }
  }

  /// ₹299 promotion → pending payment (verify through PaymentRepository).
  Future<PaymentOrder> startPromotionPayment({String paymentMethod = 'upi'}) async {
    final res = await _api.post(
      ApiEndpoints.supplierPromotion,
      body: {'paymentMethod': paymentMethod},
      parser: (json) => PaymentOrder.fromJson((json as Map)['payment']),
    );
    return res.data;
  }

  /// ₹99 monthly plan → pending payment.
  Future<PaymentOrder> startPlanPayment({String paymentMethod = 'upi'}) async {
    final res = await _api.post(
      ApiEndpoints.supplierPlanPay,
      body: {'paymentMethod': paymentMethod},
      parser: (json) => PaymentOrder.fromJson((json as Map)['payment']),
    );
    return res.data;
  }

  // ---------------------------------------------------------------------------
  // Orders
  // ---------------------------------------------------------------------------

  Future<SupplierOrder> accept(SupplierOrder order) => _orderAction(order, 'accept');

  Future<SupplierOrder> reject(SupplierOrder order, {String? reason}) =>
      _orderAction(order, 'reject', body: {if (reason != null) 'reason': reason});

  Future<SupplierOrder> markReady(SupplierOrder order) => _orderAction(order, 'ready');

  /// 20L subscription delivery done by the supplier.
  Future<SupplierOrder> markSubscriptionDelivered(SupplierOrder order) => _orderAction(order, 'deliver');

  Future<OrderTracking> tracking(SupplierOrder order) async {
    final res = await _api.get(
      ApiEndpoints.supplierOrderTracking(order.orderId),
      parser: OrderTracking.fromJson,
    );
    return res.data;
  }

  Future<SupplierOrder> _orderAction(SupplierOrder order, String action, {Map<String, dynamic>? body}) async {
    final res = await _api.post(
      ApiEndpoints.supplierOrderAction(order.orderId, action),
      body: body,
      parser: SupplierOrder.fromJson,
    );
    upsertOrder(res.data);
    return res.data;
  }

  /// Replaces an order (or adds a new one at the top).
  void upsertOrder(SupplierOrder order) {
    final index = orders.indexWhere((o) => o.orderId == order.orderId);
    if (index == -1) {
      orders.insert(0, order);
    } else {
      orders[index] = order;
    }
  }

  // ---------------------------------------------------------------------------
  // Products
  // ---------------------------------------------------------------------------

  /// Brand suggestions (admin list) + sizes for the "Add product" sheet.
  final brandSuggestions = <String>[].obs;
  final sizeSuggestions = <String>[...sizes].obs;

  Future<void> loadBrandSuggestions() async {
    if (brandSuggestions.isNotEmpty) return;
    try {
      final res = await CatalogRepository.to.supplierBrandSuggestions();
      brandSuggestions.assignAll(res.brands);
      if (res.sizes.isNotEmpty) sizeSuggestions.assignAll(res.sizes);
    } catch (_) {
      brandSuggestions.assignAll(AppConstants.brands.where((b) => b != 'RO / Can'));
    }
  }

  /// Adds a product with up to 4 photos. The price goes live at once.
  Future<SupplierProduct> addProduct({
    required String brand,
    required String size,
    int? mrp,
    required int price,
    required int stock,
    String description = '',
    List<String> imagePaths = const [],
  }) async {
    final res = await _api.multipart(
      ApiEndpoints.supplierProducts,
      fields: {'brand': brand, 'size': size, 'mrp': mrp, 'price': price, 'stock': stock, 'description': description},
      files: {for (var i = 0; i < imagePaths.length; i++) 'images#$i': UploadFile(imagePaths[i])},
      parser: SupplierProduct.fromJson,
    );
    products.insert(0, res.data);
    return res.data;
  }

  /// Edits brand / size / MRP / price; new photos are added, [removeImages] are dropped.
  Future<SupplierProduct> editProduct(
    String id, {
    String? brand,
    String? size,
    int? mrp,
    int? price,
    int? stock,
    String? description,
    List<String> newImagePaths = const [],
    List<String> removeImages = const [],
  }) async {
    final res = await _api.multipart(
      ApiEndpoints.supplierProduct(id),
      method: 'PATCH',
      fields: {
        'brand': brand,
        'size': size,
        'mrp': mrp,
        'price': price,
        'stock': stock,
        'description': description,
        if (removeImages.isNotEmpty) 'removeImages': jsonEncode(removeImages),
      },
      files: {for (var i = 0; i < newImagePaths.length; i++) 'images#$i': UploadFile(newImagePaths[i])},
      parser: SupplierProduct.fromJson,
    );
    final at = products.indexWhere((p) => p.id == id);
    if (at != -1) products[at] = res.data;
    return res.data;
  }

  /// Sets the stock to an exact number (typed or +/-).
  Future<void> updateStock(String id, int stock) async {
    final index = products.indexWhere((p) => p.id == id);
    final before = index == -1 ? null : products[index];
    if (before != null) products[index] = before.copyWith(stock: stock);
    try {
      final res = await _api.patch(ApiEndpoints.supplierProductStock(id), body: {'stock': stock}, parser: SupplierProduct.fromJson);
      final at = products.indexWhere((p) => p.id == id);
      if (at != -1) products[at] = res.data;
    } catch (_) {
      final at = products.indexWhere((p) => p.id == id);
      if (at != -1 && before != null) products[at] = before;
      rethrow;
    }
  }

  /// "Stock update" screen: save every changed row at once.
  Future<void> saveAllStock(Map<String, int> stockById) async {
    if (stockById.isEmpty) return;
    final res = await _api.put(
      ApiEndpoints.supplierStock,
      body: {'items': [for (final e in stockById.entries) {'productId': e.key, 'stock': e.value}]},
      parser: (json) => (json as List? ?? []).map(SupplierProduct.fromJson).toList(),
    );
    products.assignAll(res.data);
  }

  Future<void> setProductActive(String id, bool active) =>
      _updateProduct(id, {'isActive': active}, (p) => p.copyWith(isActive: active));

  Future<void> deleteProduct(String id) async {
    await _api.delete<dynamic>(ApiEndpoints.supplierProduct(id));
    products.removeWhere((p) => p.id == id);
  }

  /// Optimistic update; rolls back if the API rejects it.
  Future<void> _updateProduct(
    String id,
    Map<String, dynamic> body,
    SupplierProduct Function(SupplierProduct) local,
  ) async {
    final index = products.indexWhere((p) => p.id == id);
    if (index == -1) return;
    final before = products[index];
    products[index] = local(before);
    try {
      final res = await _api.patch(ApiEndpoints.supplierProduct(id), body: body, parser: SupplierProduct.fromJson);
      final at = products.indexWhere((p) => p.id == id);
      if (at != -1) products[at] = res.data;
    } catch (_) {
      final at = products.indexWhere((p) => p.id == id);
      if (at != -1) products[at] = before;
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // Reports & statement
  // ---------------------------------------------------------------------------

  Future<PayoutStatement> statement({DateTime? from, DateTime? to}) async {
    String? day(DateTime? d) => d == null ? null : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final res = await _api.get(
      ApiEndpoints.supplierStatement,
      query: {'from': day(from), 'to': day(to)},
      parser: PayoutStatement.fromJson,
    );
    return res.data;
  }

  /// month: "2026-12" (null = this month).
  Future<SupplierMonthlyReport> monthlyReport({String? month}) async {
    final res = await _api.get(
      ApiEndpoints.supplierReportMonthly,
      query: {'month': month},
      parser: SupplierMonthlyReport.fromJson,
    );
    return res.data;
  }

  Future<List<ReportMonth>> reportMonths() async {
    final res = await _api.get(
      ApiEndpoints.supplierReportMonths,
      parser: (json) => (json as List? ?? []).map(ReportMonth.fromJson).toList(),
    );
    return res.data;
  }

  /// Shop details (Account → Edit shop): any of the fields.
  Future<SupplierProfile> updateShop(Map<String, dynamic> fields) async {
    final res = await _api.patch(ApiEndpoints.supplierMe, body: fields, parser: SupplierProfile.fromJson);
    _applyProfile(res.data);
    return res.data;
  }

  /// My rating + reviews from customers.
  Future<RatingSummary> myRatings() async =>
      (await _api.get(ApiEndpoints.supplierRatings, parser: RatingSummary.fromJson)).data;

  /// Bank details + cancelled cheque (see BankForm). Empty fields keep the saved value.
  Future<void> updateBank(Map<String, Object?> fields, Map<String, UploadFile?> files) async {
    final res = await _api.multipart(ApiEndpoints.supplierMe, method: 'PATCH', fields: fields, files: files, parser: SupplierProfile.fromJson);
    _applyProfile(res.data);
  }

  /// 20L subscription prices per can for 3 / 6 / 12 months.
  Future<void> saveSubscriptionPrices(Map<int, int> can20L) async {
    await _api.put<dynamic>(ApiEndpoints.supplierSubscriptionPrices, body: {
      'can20L': {for (final e in can20L.entries) '${e.key}': e.value},
    });
  }

  /// Logout: forget the previous supplier's data.
  void clear() {
    _loaded = false;
    shopName.value = '';
    _shopArea.value = '';
    isShopOpen.value = false;
    isVerified.value = false;
    plan.value = null;
    promotionActiveUntil.value = null;
    todaysOrderCount.value = 0;
    todaysEarnings.value = 0;
    products.clear();
    orders.clear();
    payouts.clear();
    dashboard.value = null;
    ownerName.value = '';
  }
}
