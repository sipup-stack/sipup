import 'package:sipup_app/core/utils/json_utils.dart';
import 'package:sipup_app/data/models/catalog_models.dart';
import 'package:sipup_app/data/models/product.dart';

/// The same item at another shop that delivers to the customer.
class OtherShopOffer {
  final String productId;
  final String shopName;
  final String area;
  final bool isShopOpen;
  final double rating;
  final int price;
  final int? mrp;

  const OtherShopOffer({
    required this.productId,
    required this.shopName,
    this.area = '',
    this.isShopOpen = true,
    this.rating = 0,
    required this.price,
    this.mrp,
  });

  factory OtherShopOffer.fromJson(dynamic json) {
    final j = Json.map(json);
    return OtherShopOffer(
      productId: Json.string(j['productId']),
      shopName: Json.string(j['shopName']),
      area: Json.string(j['area']),
      isShopOpen: Json.boolean(j['isShopOpen'], true),
      rating: Json.decimal(j['rating']),
      price: Json.integer(j['price']),
      mrp: Json.integerOrNull(j['mrp']),
    );
  }
}

/// `GET /catalog/products/:id` – product detail screen.
class ProductDetail {
  final Product product;
  final List<String> images;
  final String description;
  final bool inStock;
  final List<({String label, String value})> highlights;
  final String? shopPhoto;
  final int shopRatingCount;

  /// Does the shop deliver to the customer's pincode? Null when no pincode is known.
  final bool? deliversToYou;
  final List<ShopReview> reviews;
  final List<OtherShopOffer> otherShops;

  const ProductDetail({
    required this.product,
    this.images = const [],
    this.description = '',
    this.inStock = true,
    this.highlights = const [],
    this.shopPhoto,
    this.shopRatingCount = 0,
    this.deliversToYou,
    this.reviews = const [],
    this.otherShops = const [],
  });

  factory ProductDetail.fromJson(dynamic json) {
    final j = Json.map(json);
    final shop = Json.map(j['shop']);
    return ProductDetail(
      product: Product.fromJson(j),
      images: Json.urls(j['images']),
      description: Json.string(j['description']),
      inStock: Json.boolean(j['inStockNow'], true),
      highlights: Json.list(j['highlights'], (e) {
        final m = Json.map(e);
        return (label: Json.string(m['label']), value: Json.string(m['value']));
      }),
      shopPhoto: Json.url(shop['photo']),
      shopRatingCount: Json.integer(shop['ratingCount']),
      deliversToYou: shop['deliversToYou'] is bool ? shop['deliversToYou'] as bool : null,
      reviews: Json.list(j['reviews'], ShopReview.fromJson),
      otherShops: Json.list(j['otherShops'], OtherShopOffer.fromJson),
    );
  }
}
