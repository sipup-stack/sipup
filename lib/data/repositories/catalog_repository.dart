import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/data/models/catalog_models.dart';
import 'package:sipup_app/data/models/product.dart';
import 'package:sipup_app/data/models/product_detail.dart';
import 'package:sipup_app/data/models/subscription.dart';

/// Products, brands, banners and shops. Delivery is pincode based: every call
/// sends the active pincode (selected address or the pincode typed on Home).
/// Without one the API uses the customer's default address.
class CatalogRepository extends GetxService {
  static CatalogRepository get to => Get.find<CatalogRepository>();

  CatalogRepository(this._api);
  final ApiProvider _api;

  /// Products cached for "Reorder" (product id → product).
  final Map<String, Product> _byId = {};

  /// Brand chips (cached after the first load).
  final brandChips = <BrandChip>[].obs;

  Map<String, dynamic> _area([String? pincode]) {
    final pin = pincode ?? (Get.isRegistered<SessionService>() ? SessionService.to.activePincode : '');
    return pin.isEmpty ? {} : {'pincode': pin};
  }

  Future<HomeFeed> home({String? pincode}) async {
    final res = await _api.get(ApiEndpoints.home, query: _area(pincode), parser: HomeFeed.fromJson);
    _remember(res.data.readyToCart);
    if (res.data.brands.isNotEmpty) brandChips.assignAll(res.data.brands);
    return res.data;
  }

  Future<Serviceability> serviceability({String? pincode}) async {
    final res = await _api.get(ApiEndpoints.serviceability, query: _area(pincode), parser: Serviceability.fromJson);
    return res.data;
  }

  Future<List<BrandChip>> brands() async {
    if (brandChips.isNotEmpty) return brandChips;
    final res = await _api.get(
      ApiEndpoints.brands,
      parser: (json) => (json as List? ?? []).map(BrandChip.fromJson).toList(),
    );
    brandChips.assignAll(res.data);
    return res.data;
  }

  /// audience: customer | supplier | delivery_partner
  Future<List<AppBanner>> banners(String audience) async {
    final res = await _api.get(
      ApiEndpoints.banners,
      query: {'audience': audience},
      parser: (json) => (json as List? ?? []).map(AppBanner.fromJson).toList(),
    );
    return res.data;
  }

  /// Catalog: every product of the shops that deliver to you.
  /// [brand] = brand name, or the "20L Can" chip (category=can).
  Future<List<Product>> products({String? brand, String? search, String? supplierId, String? pincode}) async {
    final isCan = brand == BrandChip.can.name;
    final res = await _api.get(
      ApiEndpoints.products,
      query: {
        ..._area(pincode),
        if (brand != null && !isCan) 'brand': brand,
        if (isCan) 'category': 'can',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (supplierId != null) 'supplierId': supplierId,
      },
      parser: (json) => (json as List? ?? []).map(Product.fromJson).toList(),
    );
    _remember(res.data);
    return res.data;
  }

  /// Product detail screen: photos, description, shop, reviews, other shops.
  Future<ProductDetail> product(String id) async {
    final res = await _api.get(ApiEndpoints.product(id), query: _area(), parser: ProductDetail.fromJson);
    _remember([res.data.product]);
    return res.data;
  }

  Future<List<Product>> bulkProducts({String? pincode}) async {
    final res = await _api.get(
      ApiEndpoints.bulkProducts,
      query: _area(pincode),
      parser: (json) => (json as List? ?? []).map(Product.fromJson).toList(),
    );
    return res.data;
  }

  Future<List<WaterSupplier>> subscriptionSuppliers({String? pincode}) async {
    final res = await _api.get(
      ApiEndpoints.subscriptionSuppliers,
      query: _area(pincode),
      parser: (json) => (json as List? ?? []).map(WaterSupplier.fromJson).toList(),
    );
    return res.data;
  }

  /// Shop page: photo, address, rating, products and reviews.
  Future<ShopDetail> shop(String id, {String? pincode}) async {
    final res = await _api.get(ApiEndpoints.shop(id), query: _area(pincode), parser: ShopDetail.fromJson);
    _remember(res.data.products);
    return res.data;
  }

  /// Supplier "Add product": admin brand list + size suggestions.
  Future<({List<String> brands, List<String> sizes})> supplierBrandSuggestions() async {
    final res = await _api.get(
      ApiEndpoints.supplierBrandSuggestions,
      parser: (json) {
        final m = json as Map;
        return (
          brands: (m['brands'] as List? ?? []).map((e) => e.toString()).toList(),
          sizes: (m['sizes'] as List? ?? []).map((e) => e.toString()).toList(),
        );
      },
    );
    return res.data;
  }

  /// Looks up a product by id for "Reorder" (loads the catalog once if needed).
  Future<Product?> productById(String id) async {
    if (!_byId.containsKey(id)) await products();
    return _byId[id];
  }

  /// Older order lines used SKUs.
  Future<Product?> productBySku(String sku) => productById(sku);

  void _remember(List<Product> items) {
    for (final p in items) {
      _byId[p.id] = p;
      if (p.sku.isNotEmpty) _byId.putIfAbsent(p.sku, () => p);
    }
  }
}
