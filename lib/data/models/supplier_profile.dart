import 'package:sipup_app/core/network/api_config.dart';
import 'package:sipup_app/core/utils/json_utils.dart';
import 'package:sipup_app/data/models/bank_info.dart';
import 'package:sipup_app/data/models/catalog_models.dart';
import 'package:sipup_app/data/models/supplier_models.dart';

/// ₹99/month plan (first month free).
class SupplierPlan {
  final int monthlyFee;
  final DateTime joinedOn;
  final bool isFreeMonth;
  final DateTime renewsOn;
  final bool isActive;

  const SupplierPlan({
    required this.monthlyFee,
    required this.joinedOn,
    required this.isFreeMonth,
    required this.renewsOn,
    required this.isActive,
  });

  factory SupplierPlan.fromJson(dynamic json) {
    final j = Json.map(json);
    return SupplierPlan(
      monthlyFee: Json.integer(j['monthlyFee'], 99),
      joinedOn: Json.date(j['joinedOn']),
      isFreeMonth: Json.boolean(j['isFreeMonth']),
      renewsOn: Json.date(j['renewsOn'] ?? j['activeUntil']),
      isActive: Json.boolean(j['isActive'], true),
    );
  }
}

/// ₹299 shop promotion.
class SupplierPromotion {
  final int fee;
  final bool isActive;
  final DateTime? activeUntil;

  const SupplierPromotion({required this.fee, required this.isActive, this.activeUntil});

  factory SupplierPromotion.fromJson(dynamic json) {
    final j = Json.map(json);
    return SupplierPromotion(
      fee: Json.integer(j['fee'], 299),
      isActive: Json.boolean(j['isActive']),
      activeUntil: Json.dateOrNull(j['activeUntil']),
    );
  }
}

/// `GET /suppliers/me` and the registration response.
class SupplierProfile {
  final String id;
  final String shopName;
  final String ownerName;
  final String shopArea;
  final bool isShopOpen;
  final bool isVerified;
  final String verificationStatus;
  final String? rejectionReason;
  final double rating;
  final SupplierPlan? plan;
  final SupplierPromotion? promotion;
  final String whatsapp;
  final String email;
  final String addressLine;
  final String area;
  final String city;
  final String state;
  final String pincode;
  final double? lat;
  final double? lng;
  final bool offersSubscription;
  final Map<int, int> can20LPrices;
  final DateTime? submittedAt;
  final String gstin;
  final BankInfo bank;

  /// Pincodes the shop delivers to (own pincode first). Customers of these
  /// pincodes see the shop.
  final List<String> servicePincodes;

  /// Verification documents: aadhaarFront, aadhaarBack, selfie, shopPhoto, shopDocument (URLs).
  final Map<String, String> documents;

  const SupplierProfile({
    required this.id,
    required this.shopName,
    this.ownerName = '',
    this.shopArea = '',
    this.isShopOpen = false,
    this.isVerified = false,
    this.verificationStatus = 'pending',
    this.rejectionReason,
    this.rating = 0,
    this.plan,
    this.promotion,
    this.whatsapp = '',
    this.email = '',
    this.addressLine = '',
    this.area = '',
    this.city = '',
    this.state = '',
    this.pincode = '',
    this.lat,
    this.lng,
    this.offersSubscription = false,
    this.can20LPrices = const {},
    this.submittedAt,
    this.gstin = '',
    this.bank = const BankInfo(),
    this.servicePincodes = const [],
    this.documents = const {},
  });

  String get fullAddress => [addressLine, area, city, state, pincode].where((p) => p.isNotEmpty).join(', ');

  factory SupplierProfile.fromJson(dynamic json) {
    final j = Json.map(json);
    return SupplierProfile(
      id: Json.string(j['id']),
      shopName: Json.string(j['shopName']),
      ownerName: Json.string(j['ownerName']),
      shopArea: Json.string(j['shopArea']),
      isShopOpen: Json.boolean(j['isShopOpen']),
      isVerified: Json.boolean(j['isVerified']),
      verificationStatus: Json.string(j['verificationStatus'], 'pending'),
      rejectionReason: Json.stringOrNull(j['rejectionReason']),
      rating: Json.decimal(j['rating']),
      plan: j['plan'] == null ? null : SupplierPlan.fromJson(j['plan']),
      promotion: j['promotion'] == null ? null : SupplierPromotion.fromJson(j['promotion']),
      whatsapp: Json.string(j['whatsapp']),
      email: Json.string(j['email']),
      addressLine: Json.string(Json.map(j['address'])['line']),
      area: Json.string(Json.map(j['address'])['area']),
      city: Json.string(Json.map(j['address'])['city']),
      state: Json.string(Json.map(j['address'])['state']),
      pincode: Json.string(Json.map(j['address'])['pincode']),
      lat: Json.decimalOrNull(j['lat']),
      lng: Json.decimalOrNull(j['lng']),
      offersSubscription: Json.boolean(j['offersSubscription']),
      can20LPrices: {
        for (final e in Json.map(Json.map(j['subscriptionPrices'])['can20L']).entries)
          if (int.tryParse(e.key) != null && Json.integerOrNull(e.value) != null) int.parse(e.key): Json.integer(e.value),
      },
      submittedAt: Json.dateOrNull(j['submittedAt']),
      gstin: Json.string(j['gstin']),
      bank: BankInfo.fromJson(j['bank']),
      servicePincodes: Json.strings(j['servicePincodes']),
      documents: {
        for (final e in Json.map(j['documents']).entries)
          if (e.value is String && (e.value as String).startsWith('http')) e.key: ApiConfig.fileUrl(e.value as String),
      },
    );
  }
}

/// `GET /suppliers/me/dashboard`.
class SupplierDashboard {
  final String shopName;
  final String ownerName;
  final String shopArea;
  final String shopAddress;
  final bool isShopOpen;
  final bool isVerified;
  final bool offersSubscription;
  final double rating;
  final int todayOrders;
  final int todayDelivered;
  final int todayEarnings;
  final int todaySubscriptionDeliveries;
  final int todaySubscriptionCans;
  final int monthOrders;
  final int monthEarnings;
  final int pendingOrders;
  final int inProgress;
  final int productsTotal;
  final int productsLive;
  final int lowStockItems;
  final int outOfStockItems;
  final int stockUnits;
  final int stockValue;
  final int activeSubscribers;
  final List<SupplierOrder> newOrders;
  final List<AppBanner> banners;
  final int unreadNotifications;
  final SupplierPlan plan;
  final int upcomingPayout;

  const SupplierDashboard({
    required this.shopName,
    this.ownerName = '',
    required this.shopArea,
    this.shopAddress = '',
    required this.isShopOpen,
    required this.isVerified,
    this.offersSubscription = false,
    this.rating = 0,
    required this.todayOrders,
    this.todayDelivered = 0,
    required this.todayEarnings,
    this.todaySubscriptionDeliveries = 0,
    this.todaySubscriptionCans = 0,
    this.monthOrders = 0,
    this.monthEarnings = 0,
    this.pendingOrders = 0,
    required this.inProgress,
    this.productsTotal = 0,
    this.productsLive = 0,
    required this.lowStockItems,
    this.outOfStockItems = 0,
    this.stockUnits = 0,
    this.stockValue = 0,
    this.activeSubscribers = 0,
    required this.newOrders,
    this.banners = const [],
    this.unreadNotifications = 0,
    required this.plan,
    required this.upcomingPayout,
  });

  factory SupplierDashboard.fromJson(dynamic json) {
    final j = Json.map(json);
    final shop = Json.map(j['shop']);
    final today = Json.map(j['today']);
    final month = Json.map(j['month']);
    final inv = Json.map(j['inventory']);
    return SupplierDashboard(
      shopName: Json.string(shop['name']),
      ownerName: Json.string(shop['ownerName']),
      shopArea: Json.string(shop['area']),
      shopAddress: Json.string(shop['address']),
      isShopOpen: Json.boolean(shop['isShopOpen']),
      isVerified: Json.boolean(shop['isVerified']),
      offersSubscription: Json.boolean(shop['offersSubscription']),
      rating: Json.decimal(shop['rating']),
      todayOrders: Json.integer(today['orders']),
      todayDelivered: Json.integer(today['delivered']),
      todayEarnings: Json.integer(today['earnings']),
      todaySubscriptionDeliveries: Json.integer(today['subscriptionDeliveries']),
      todaySubscriptionCans: Json.integer(today['subscriptionCans']),
      monthOrders: Json.integer(month['orders']),
      monthEarnings: Json.integer(month['earnings']),
      pendingOrders: Json.integer(j['pendingOrders']),
      inProgress: Json.integer(j['inProgress']),
      productsTotal: Json.integer(inv['products']),
      productsLive: Json.integer(inv['live']),
      lowStockItems: Json.integer(inv['lowStock'] ?? j['lowStockItems']),
      outOfStockItems: Json.integer(inv['outOfStock']),
      stockUnits: Json.integer(inv['units']),
      stockValue: Json.integer(inv['stockValue']),
      activeSubscribers: Json.integer(j['activeSubscribers']),
      newOrders: Json.list(j['newOrders'], SupplierOrder.fromJson),
      banners: Json.list(j['banners'], AppBanner.fromJson),
      unreadNotifications: Json.integer(j['unreadNotifications']),
      plan: SupplierPlan.fromJson(j['plan']),
      upcomingPayout: Json.integer(j['upcomingPayout']),
    );
  }
}

/// `GET /suppliers/me/orders` → { orders, counts }.
class SupplierOrderList {
  final List<SupplierOrder> orders;
  final int newCount;
  final int activeCount;
  final int doneCount;

  const SupplierOrderList({
    required this.orders,
    this.newCount = 0,
    this.activeCount = 0,
    this.doneCount = 0,
  });

  factory SupplierOrderList.fromJson(dynamic json) {
    final j = Json.map(json);
    final counts = Json.map(j['counts']);
    return SupplierOrderList(
      orders: Json.list(j['orders'], SupplierOrder.fromJson),
      newCount: Json.integer(counts['new']),
      activeCount: Json.integer(counts['active']),
      doneCount: Json.integer(counts['done']),
    );
  }
}

/// `GET /suppliers/me/payouts` → { upcoming, payouts }.
class SupplierPayoutList {
  final int upcoming;
  final List<SupplierPayout> payouts;

  const SupplierPayoutList({required this.upcoming, required this.payouts});

  factory SupplierPayoutList.fromJson(dynamic json) {
    final j = Json.map(json);
    return SupplierPayoutList(
      upcoming: Json.integer(j['upcoming']),
      payouts: Json.list(j['payouts'], SupplierPayout.fromJson),
    );
  }
}
