import 'package:sipup_app/core/utils/json_utils.dart';
import 'package:sipup_app/data/models/customer_order.dart';
import 'package:sipup_app/data/models/product.dart';
import 'package:sipup_app/data/models/subscription.dart';

/// Home / supplier dashboard banner (managed in the admin panel).
class AppBanner {
  final String id;
  final String title;
  final String subtitle;
  final String? image;
  final String ctaLabel;

  /// "catalog", "subscription", "bulk", "custom_packaging", "brand:<name>",
  /// "stock", "products", "payouts" or an https link.
  final String link;
  final List<int> colors;

  const AppBanner({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.image,
    this.ctaLabel = '',
    this.link = '',
    this.colors = const [0xFF1767EF, 0xFF37C7F4],
  });

  factory AppBanner.fromJson(dynamic json) {
    final j = Json.map(json);
    final colors = Json.strings(j['colors']).map(_hex).whereType<int>().toList();
    return AppBanner(
      id: Json.string(j['id']),
      title: Json.string(j['title']),
      subtitle: Json.string(j['subtitle']),
      image: Json.url(j['image']),
      ctaLabel: Json.string(j['ctaLabel']),
      link: Json.string(j['link']),
      colors: colors.length >= 2 ? colors.take(2).toList() : const [0xFF1767EF, 0xFF37C7F4],
    );
  }

  static int? _hex(String value) {
    final clean = value.replaceAll('#', '').trim();
    if (clean.length != 6) return null;
    final v = int.tryParse(clean, radix: 16);
    return v == null ? null : 0xFF000000 | v;
  }
}

/// Brand chip on Home / Catalog. The first chip is the "20L Can" category.
class BrandChip {
  final String id;
  final String name;
  final String? logo;
  final bool isCategory;

  const BrandChip({required this.id, required this.name, this.logo, this.isCategory = false});

  static const can = BrandChip(id: 'can', name: '20L Can', isCategory: true);

  factory BrandChip.fromJson(dynamic json) {
    final j = Json.map(json);
    return BrandChip(
      id: Json.string(j['id']),
      name: Json.string(j['name']),
      logo: Json.url(j['logo']),
      isCategory: Json.boolean(j['isCategory']),
    );
  }
}

/// "Is SipUp available here?" (Home location strip).
class Serviceability {
  /// available | shops_closed | coming_soon_nearby | unavailable
  final String status;
  final bool serviceable;
  final String message;
  final int shopsNearby;
  final double? nearestShopKm;
  final String? city;

  const Serviceability({
    required this.status,
    required this.serviceable,
    required this.message,
    this.shopsNearby = 0,
    this.nearestShopKm,
    this.city,
  });

  static const unknown = Serviceability(status: 'unknown', serviceable: false, message: 'Checking your location…');

  bool get isUnknown => status == 'unknown';

  factory Serviceability.fromJson(dynamic json) {
    final j = Json.map(json);
    return Serviceability(
      status: Json.string(j['status'], 'unavailable'),
      serviceable: Json.boolean(j['serviceable']),
      message: Json.string(j['message']),
      shopsNearby: Json.integer(j['shopsNearby']),
      nearestShopKm: Json.decimalOrNull(j['nearestShopKm']),
      city: Json.stringOrNull(j['city']),
    );
  }
}

/// `GET /catalog/home` – everything the Customer Home screen needs in one call.
class HomeFeed {
  final String deliveryPromise;
  final bool demoLocation;
  /// Pincode the shops were listed for ('' = server used the default address).
  final String pincode;
  final Serviceability serviceability;
  final List<AppBanner> banners;
  final List<BrandChip> brands;
  final List<Product> readyToCart;
  final List<WaterSupplier> subscriptionSuppliers;
  final int shopsNearby;
  final CustomerOrder? activeOrder;
  final CustomerOrder? lastDelivered;
  final ActiveSubscription? activeSubscription;

  const HomeFeed({
    this.deliveryPromise = '',
    this.demoLocation = false,
    this.pincode = '',
    this.serviceability = Serviceability.unknown,
    this.banners = const [],
    this.brands = const [],
    this.readyToCart = const [],
    this.subscriptionSuppliers = const [],
    this.shopsNearby = 0,
    this.activeOrder,
    this.lastDelivered,
    this.activeSubscription,
  });

  factory HomeFeed.fromJson(dynamic json) {
    final j = Json.map(json);
    return HomeFeed(
      deliveryPromise: Json.string(j['deliveryPromise']),
      demoLocation: Json.boolean(j['demoLocation']),
      pincode: Json.string(j['pincode']),
      serviceability: j['serviceability'] == null ? Serviceability.unknown : Serviceability.fromJson(j['serviceability']),
      banners: Json.list(j['banners'], AppBanner.fromJson),
      brands: Json.list(j['brands'], BrandChip.fromJson),
      readyToCart: Json.list(j['readyToCart'] ?? j['quickAdd'], Product.fromJson),
      subscriptionSuppliers: Json.list(j['subscriptionSuppliers'], WaterSupplier.fromJson),
      shopsNearby: Json.integer(j['shopsNearby']),
      activeOrder: j['activeOrder'] == null ? null : CustomerOrder.fromJson(j['activeOrder']),
      lastDelivered: j['lastDelivered'] == null ? null : CustomerOrder.fromJson(j['lastDelivered']),
      activeSubscription: j['activeSubscription'] == null ? null : ActiveSubscription.fromJson(j['activeSubscription']),
    );
  }
}

/// A customer review on the shop page.
class ShopReview {
  final String name;
  final int stars;
  final String comment;
  final List<String> tags;
  final DateTime? at;

  const ShopReview({required this.name, required this.stars, this.comment = '', this.tags = const [], this.at});

  factory ShopReview.fromJson(dynamic json) {
    final j = Json.map(json);
    return ShopReview(
      name: Json.string(j['name'], 'Customer'),
      stars: Json.integer(j['stars']),
      comment: Json.string(j['comment']),
      tags: Json.strings(j['tags']),
      at: Json.dateOrNull(j['at']),
    );
  }
}

/// `GET /catalog/suppliers/:id` – shop page.
class ShopDetail {
  final WaterSupplier shop;
  final List<Product> products;
  final List<ShopReview> reviews;

  const ShopDetail({required this.shop, this.products = const [], this.reviews = const []});

  factory ShopDetail.fromJson(dynamic json) {
    final j = Json.map(json);
    return ShopDetail(
      shop: WaterSupplier.fromJson(j),
      products: Json.list(j['products'], Product.fromJson),
      reviews: Json.list(j['reviews'], ShopReview.fromJson),
    );
  }
}

/// `POST /orders/quote` – the real bill from the shop of the cart.
class CartQuote {
  final String supplierId;
  final String supplierName;
  final String supplierArea;
  final int itemTotal;
  final int deliveryFee;
  final int toPay;
  final double distanceKm;
  final int deliveryMinutes;
  final int amountForFreeDelivery;

  const CartQuote({
    required this.supplierId,
    required this.supplierName,
    this.supplierArea = '',
    required this.itemTotal,
    required this.deliveryFee,
    required this.toPay,
    required this.distanceKm,
    this.deliveryMinutes = 12,
    this.amountForFreeDelivery = 0,
  });

  factory CartQuote.fromJson(dynamic json) {
    final j = Json.map(json);
    final supplier = Json.map(j['supplier']);
    return CartQuote(
      supplierId: Json.string(supplier['id']),
      supplierName: Json.string(supplier['name']),
      supplierArea: Json.string(supplier['area']),
      itemTotal: Json.integer(j['itemTotal']),
      deliveryFee: Json.integer(j['deliveryFee']),
      toPay: Json.integer(j['toPay']),
      distanceKm: Json.decimal(j['distanceKm']),
      deliveryMinutes: Json.integer(j['deliveryMinutes'], 12),
      amountForFreeDelivery: Json.integer(j['amountForFreeDelivery']),
    );
  }
}
