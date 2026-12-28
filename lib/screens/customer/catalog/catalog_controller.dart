import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/storage/local_storage_service.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/catalog_models.dart';
import 'package:sipup_app/data/models/product.dart';
import 'package:sipup_app/data/repositories/catalog_repository.dart';

/// Order Water catalogue: every product of the shops that deliver to the
/// customer's locality, brand cards (incl. 20L Can) and search.
class CatalogController extends GetxController {
  final _catalog = CatalogRepository.to;
  final _storage = LocalStorageService.to;

  static const sizeFilters = ['All sizes', '300ml', '500ml', '1L', '2L', '20L'];
  static const sortOptions = ['Nearest', 'Price: low to high', 'Rating'];

  final state = ViewState.loading.obs;
  final errorMessage = ''.obs;
  final products = <Product>[].obs;
  final brands = <BrandChip>[].obs;

  /// null = All brands.
  final brand = RxnString();
  final sizeIndex = 0.obs;
  final sortIndex = 0.obs;
  final query = ''.obs;
  final recentSearches = <String>[].obs;
  final searchController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    final arg = Get.arguments;
    if (arg is String && arg.isNotEmpty) brand.value = arg;
    recentSearches.assignAll(_storage.recentSearches);
    // Server search after the user stops typing; remember the search too.
    debounce<String>(query, (_) => load(), time: const Duration(milliseconds: 450));
    debounce<String>(query, _rememberSearch, time: const Duration(milliseconds: 1500));
    _loadBrands();
    load();
  }

  Future<void> _loadBrands() async {
    try {
      brands.assignAll(await _catalog.brands());
    } catch (_) {}
  }

  Future<void> load() async {
    if (products.isEmpty) state.value = ViewState.loading;
    try {
      products.assignAll(await _catalog.products(brand: brand.value, search: query.value));
      state.value = products.isEmpty ? ViewState.empty : ViewState.success;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      state.value = ViewState.error;
    }
  }

  void selectBrand(BrandChip? chip) {
    brand.value = chip?.name;
    load();
  }

  /// Size + sort run on the phone.
  List<Product> get filtered {
    final size = sizeFilters[sizeIndex.value];
    final list = products.where((p) => sizeIndex.value == 0 || p.sizeLabel.replaceAll(' ', '').toLowerCase().startsWith(size.toLowerCase())).toList();
    switch (sortIndex.value) {
      case 1:
        list.sort((a, b) => a.price.compareTo(b.price));
      case 2:
        list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return list;
  }

  Future<void> _rememberSearch(String value) async {
    if (value.trim().length < 2 || products.isEmpty) return;
    await _storage.addRecentSearch(value);
    recentSearches.assignAll(_storage.recentSearches);
  }

  void applyRecent(String value) {
    searchController.text = value;
    query.value = value;
  }

  Future<void> clearRecent() async {
    await _storage.clearRecentSearches();
    recentSearches.clear();
  }

  void clearFilters() {
    brand.value = null;
    sizeIndex.value = 0;
    sortIndex.value = 0;
    query.value = '';
    searchController.clear();
    load();
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }
}
