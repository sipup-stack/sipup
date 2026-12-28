/// Business rules shared across screens. Change them here only.
class AppConstants {
  AppConstants._();

  static const String supportPhone = '1800-SIP-UP';
  static const String partnerDeskPhone = '1800-SIP-UP';
  static const String defaultCity = 'Raipur';

  /// Customer-facing brands (same list as the API `BRANDS`).
  /// Client rule: "Other Brands", never "City Local".
  static const List<String> brands = [
    'Bisleri',
    'Kinley',
    'Bailley',
    'Aquafina',
    'Champa Sure',
    'Other Brands',
    'RO / Can',
  ];

  // ---------------- Delivery ----------------
  /// Promise shown in the app (client: 10–15 minutes within 1–2 km).
  static const String deliveryPromise = '10–15 min';

  /// Distance-based delivery fee (₹) for retail orders.
  static const int deliveryFeeUpTo1Km = 10;
  static const int deliveryFeeUpTo2Km = 15;

  /// Retail orders at or above this value get free delivery.
  static const int freeDeliveryAbove = 100;

  /// Bulk orders are delivered by 3/4-wheeler partners.
  static const int bulkDeliveryFee = 80;

  // ---------------- Subscription ----------------
  static const int minSubscriptionMonths = 3;

  /// Refundable deposit per can.
  static const int depositPer20LCan = 150;
  static const int depositPer5LJar = 80;

  // ---------------- Custom packaging ----------------
  static const int minCustomPackagingBottles = 500;

  // ---------------- Partners ----------------
  static const int supplierMonthlyPlan = 99;
  static const int supplierPromotion = 299;

  // ---------------- Uploads ----------------
  static const int maxUploadMb = 5;
  static const List<String> documentExtensions = ['pdf', 'jpg', 'jpeg', 'png'];
  static const List<String> imageExtensions = ['jpg', 'jpeg', 'png'];
}
