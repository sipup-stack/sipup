import 'package:sipup_app/core/utils/json_utils.dart';

enum ProductCategory { bottle, can, bulkCase }

/// Shop that sells a product (shown on every product card).
class ProductShop {
  final String id;
  final String name;
  final String area;
  final String city;
  final double? distanceKm;
  final bool isShopOpen;
  final double rating;

  const ProductShop({
    required this.id,
    required this.name,
    this.area = '',
    this.city = '',
    this.distanceKm,
    this.isShopOpen = true,
    this.rating = 0,
  });

  factory ProductShop.fromJson(dynamic json) {
    final j = Json.map(json);
    return ProductShop(
      id: Json.string(j['id']),
      name: Json.string(j['name']),
      area: Json.string(j['area']),
      city: Json.string(j['city']),
      distanceKm: Json.decimalOrNull(j['distanceKm']),
      isShopOpen: Json.boolean(j['isShopOpen'], true),
      rating: Json.decimal(j['rating']),
    );
  }

  String get distanceLabel {
    final d = distanceKm;
    if (d == null) return '';
    return d < 1 ? '${(d * 1000).round()} m' : '${d.toStringAsFixed(1)} km';
  }
}

/// A shop's product as the customer sees it: brand, shop (business) name,
/// rating, price (set in the app), MRP and photo. [id] is the shop product id
/// sent in cart requests.
class Product {
  final String id;
  final String sku;
  final String brand;
  final int sizeMl;
  final String? sizeText;
  final int price;
  final int? mrp;
  final ProductCategory category;

  /// Bottles per case for bulk products.
  final int unitsPerCase;
  final int inStock;
  final String? image;
  final double rating;
  final int ratingCount;
  final ProductShop? shop;

  const Product({
    required this.id,
    required this.brand,
    required this.sizeMl,
    required this.price,
    this.sku = '',
    this.sizeText,
    this.mrp,
    this.category = ProductCategory.bottle,
    this.unitsPerCase = 1,
    this.inStock = 99,
    this.image,
    this.rating = 0,
    this.ratingCount = 0,
    this.shop,
  });

  /// `GET /catalog/products`, `/catalog/bulk-products`, home `readyToCart`.
  factory Product.fromJson(dynamic json) {
    final j = Json.map(json);
    return Product(
      id: Json.string(j['id']),
      sku: Json.string(j['sku']),
      brand: Json.string(j['brand']),
      sizeMl: Json.integer(j['sizeMl']),
      sizeText: Json.stringOrNull(j['sizeLabel']),
      price: Json.integer(j['price']),
      mrp: Json.integerOrNull(j['mrp']),
      category: Json.enumByName(ProductCategory.values, j['category'], ProductCategory.bottle),
      unitsPerCase: Json.integer(j['unitsPerCase'], 1),
      inStock: Json.integer(j['inStock'], 99),
      image: Json.url(j['image']),
      rating: Json.decimal(j['rating']),
      ratingCount: Json.integer(j['ratingCount']),
      shop: j['supplier'] == null ? null : ProductShop.fromJson(j['supplier']),
    );
  }

  String get sizeLabel {
    if (sizeText != null && sizeText!.isNotEmpty) return sizeText!;
    if (sizeMl >= 1000) {
      final litres = sizeMl / 1000;
      return litres == litres.roundToDouble() ? '${litres.toInt()}L' : '${litres.toStringAsFixed(1)}L';
    }
    return '${sizeMl}ml';
  }

  bool get isCan => category == ProductCategory.can;
  bool get isBulkCase => category == ProductCategory.bulkCase;

  /// Shop closed → card shows "Shop closed" and cannot be added.
  bool get isAvailable => (shop?.isShopOpen ?? true) && inStock > 0;

  int? get discountPercent {
    final m = mrp;
    if (m == null || m <= price || m == 0) return null;
    return (((m - price) / m) * 100).round();
  }

  String get shopName => shop?.name ?? '';
  String? get shopId => shop?.id;

  String get title {
    if (isBulkCase) return '$sizeLabel · Case of $unitsPerCase';
    if (isCan) return '$brand $sizeLabel${sizeLabel.toLowerCase().contains('can') || sizeLabel.toLowerCase().contains('jar') ? '' : ' Can'}';
    return '$brand Water $sizeLabel';
  }
}
