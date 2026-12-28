import 'dart:math';

import 'package:get/get.dart';

import 'package:sipup_app/core/constants/app_constants.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/data/models/catalog_models.dart';
import 'package:sipup_app/data/models/product.dart';
import 'package:sipup_app/data/repositories/order_repository.dart';

class CartLine {
  final Product product;
  final int quantity;

  const CartLine(this.product, this.quantity);

  int get amount => product.price * quantity;
}

/// App-wide retail cart (registered permanently in the initial binding).
///
/// Totals show instantly from local prices; the API quote (nearest shop that
/// has every item, real distance and delivery fee) replaces them a moment
/// after the cart changes. The server always charges its own total.
class CartController extends GetxController {
  static CartController get to => Get.find<CartController>();

  final _quantities = <String, int>{}.obs;
  final Map<String, Product> _products = {};

  final quote = Rxn<CartQuote>();
  final quoteError = ''.obs;
  final isQuoting = false.obs;

  @override
  void onInit() {
    super.onInit();
    debounce<Map<String, int>>(_quantities, (_) => refreshQuote(), time: const Duration(milliseconds: 600));
  }

  int quantityOf(Product product) => _quantities[product.id] ?? 0;

  /// Shop of the items in the cart (one shop per order keeps 10–15 min delivery).
  String? get cartShopId => lines.isEmpty ? null : lines.first.product.shopId;
  String get cartShopName => lines.isEmpty ? '' : lines.first.product.shopName;

  void add(Product product) {
    if (!product.isAvailable) {
      AppSnackbar.info('Shop closed', '${product.shopName.isEmpty ? 'This shop' : product.shopName} is not taking orders right now.');
      return;
    }
    final shopId = cartShopId;
    if (shopId != null && product.shopId != null && shopId != product.shopId) {
      _askReplace(product);
      return;
    }
    if (quantityOf(product) >= product.inStock) {
      AppSnackbar.info('Limited stock', 'Only ${product.inStock} available at ${product.shopName}.');
      return;
    }
    _products[product.id] = product;
    _quantities[product.id] = quantityOf(product) + 1;
  }

  Future<void> _askReplace(Product product) async {
    final replace = await AppDialogs.confirm(
      title: 'Replace cart items?',
      message: 'Your cart has items from $cartShopName. One order comes from one shop. Remove them and add this item from ${product.shopName}?',
      confirmText: 'Replace',
    );
    if (!replace) return;
    clear();
    _products[product.id] = product;
    _quantities[product.id] = 1;
  }

  void remove(Product product) {
    final current = quantityOf(product);
    if (current <= 1) {
      _quantities.remove(product.id);
    } else {
      _quantities[product.id] = current - 1;
    }
  }

  void addAll(Product product, int quantity) {
    _products[product.id] = product;
    _quantities[product.id] = quantityOf(product) + quantity;
  }

  void clear() {
    _quantities.clear();
    quote.value = null;
    quoteError.value = '';
  }

  bool get isEmpty => _quantities.isEmpty;

  List<CartLine> get lines => _quantities.entries
      .where((entry) => _products.containsKey(entry.key))
      .map((entry) => CartLine(_products[entry.key]!, entry.value))
      .toList();

  /// Request body items (`productId` = shop product id).
  List<CartItemRequest> get requestItems =>
      _quantities.entries.map((e) => CartItemRequest(e.key, e.value)).toList();

  int get itemCount => _quantities.values.fold(0, (sum, qty) => sum + qty);

  int get itemTotal => lines.fold(0, (sum, line) => sum + line.amount);

  /// Quote is only trusted while it matches the current cart total.
  CartQuote? get _liveQuote {
    final q = quote.value;
    return q != null && q.itemTotal == itemTotal ? q : null;
  }

  double get distanceKm => _liveQuote?.distanceKm ?? 0.5;

  /// Distance-based fee, waived above [AppConstants.freeDeliveryAbove].
  int get deliveryFee {
    if (isEmpty) return 0;
    final live = _liveQuote;
    if (live != null) return live.deliveryFee;
    if (itemTotal >= AppConstants.freeDeliveryAbove) return 0;
    // Rough guess until the quote arrives (₹10 same pincode / ₹15 nearby pincode).
    return AppConstants.deliveryFeeUpTo1Km;
  }

  int get toPay => _liveQuote?.toPay ?? itemTotal + deliveryFee;

  int get amountForFreeDelivery =>
      _liveQuote?.amountForFreeDelivery ?? max(0, AppConstants.freeDeliveryAbove - itemTotal);

  /// Pincode based now: distance is usually unknown (0) → empty label.
  String get distanceLabel => distanceKm <= 0
      ? ''
      : distanceKm < 1
          ? '${(distanceKm * 1000).round()} m'
          : '${distanceKm.toStringAsFixed(1)} km';

  /// Shop that will deliver (from the quote).
  String? get shopName => _liveQuote?.supplierName;

  /// Asks the API for the real bill. Errors (e.g. "out of stock nearby")
  /// are kept in [quoteError] for the cart to show.
  Future<CartQuote?> refreshQuote() async {
    if (isEmpty) {
      quote.value = null;
      quoteError.value = '';
      return null;
    }
    isQuoting.value = true;
    try {
      final address = SessionService.to.selectedAddress;
      quote.value = await OrderRepository.to.quote(
        items: requestItems,
        address: address.isEmpty ? null : address,
      );
      quoteError.value = '';
      return quote.value;
    } on ApiException catch (e) {
      quote.value = null;
      quoteError.value = e.message;
      return null;
    } finally {
      isQuoting.value = false;
    }
  }
}
