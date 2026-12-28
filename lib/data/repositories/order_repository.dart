import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/data/models/catalog_models.dart';
import 'package:sipup_app/data/models/customer_order.dart';
import 'package:sipup_app/data/models/delivery_address.dart';
import 'package:sipup_app/data/models/payment_models.dart';
import 'package:sipup_app/data/models/tracking_models.dart';

/// Item sent to the API: catalog SKU + quantity.
class CartItemRequest {
  final String productId;
  final int quantity;

  const CartItemRequest(this.productId, this.quantity);

  Map<String, dynamic> toJson() => {'productId': productId, 'quantity': quantity};
}

/// Customer orders: quote, retail checkout, status, cancel, rating.
///
/// [orders] is reactive so Home and My Orders refresh after any change.
class OrderRepository extends GetxService {
  static OrderRepository get to => Get.find<OrderRepository>();

  OrderRepository(this._api);
  final ApiProvider _api;

  final orders = <CustomerOrder>[].obs;

  /// Address body: saved id, else inline fields (+ GPS when known).
  Map<String, dynamic> _addressBody(DeliveryAddress address) =>
      address.id != null ? {'addressId': address.id} : {'address': address.toJson()};


  // ---------------------------------------------------------------------------
  // Read
  // ---------------------------------------------------------------------------

  /// All active + past orders (payment-pending ones are hidden by the API).
  Future<List<CustomerOrder>> fetchOrders() async {
    final res = await _api.get(
      ApiEndpoints.orders,
      parser: (json) => (json as List? ?? []).map(CustomerOrder.fromJson).toList(),
    );
    orders.assignAll(res.data);
    return res.data;
  }

  /// Full order (incl. delivery code and reorder items).
  Future<CustomerOrder> fetchOrder(String orderId) async {
    final res = await _api.get(ApiEndpoints.order(orderId), parser: CustomerOrder.fromJson);
    _upsert(res.data);
    return res.data;
  }

  Future<OrderTracking> tracking(String orderId) async =>
      (await _api.get(ApiEndpoints.orderTracking(orderId), parser: OrderTracking.fromJson)).data;

  // ---------------------------------------------------------------------------
  // Checkout
  // ---------------------------------------------------------------------------

  /// Real bill from the nearest shop that has every item in stock.
  Future<CartQuote> quote({
    required List<CartItemRequest> items,
    bool bulk = false,
    DeliveryAddress? address,
  }) async {
    final res = await _api.post(
      ApiEndpoints.orderQuote,
      body: {
        'type': bulk ? 'bulk' : 'retail',
        'items': items.map((i) => i.toJson()).toList(),
        if (address != null && !address.isEmpty) ..._addressBody(address),
      },
      parser: CartQuote.fromJson,
    );
    return res.data;
  }

  /// Creates a retail order with a pending payment. Pay with [OrderCheckout.payment].
  Future<OrderCheckout> createRetail({
    required List<CartItemRequest> items,
    required DeliveryAddress address,
    required String mobile,
    required String paymentMethod,
  }) async {
    final res = await _api.post(
      ApiEndpoints.orders,
      body: {
        'items': items.map((i) => i.toJson()).toList(),
        ..._addressBody(address),
        'mobile': mobile,
        'paymentMethod': paymentMethod,
      },
      parser: OrderCheckout.fromJson,
    );
    return res.data;
  }

  /// Pay a custom packaging quote once SipUp has priced it.
  Future<OrderCheckout> payQuote(String orderId, {required String paymentMethod}) async {
    final res = await _api.post(
      ApiEndpoints.payQuote(orderId),
      body: {'paymentMethod': paymentMethod},
      parser: OrderCheckout.fromJson,
    );
    return res.data;
  }

  // ---------------------------------------------------------------------------
  // After the order
  // ---------------------------------------------------------------------------

  Future<CustomerOrder> cancel(String orderId, {String? reason}) async {
    final res = await _api.post(
      ApiEndpoints.cancelOrder(orderId),
      body: {if (reason != null) 'reason': reason},
      parser: CustomerOrder.fromJson,
    );
    _upsert(res.data);
    return res.data;
  }

  Future<CustomerOrder> rate(
    String orderId, {
    required int riderRating,
    required int supplierRating,
    List<String> tags = const [],
    String? comment,
  }) async {
    final res = await _api.post(
      ApiEndpoints.rateOrder(orderId),
      body: {
        'riderRating': riderRating,
        'supplierRating': supplierRating,
        'tags': tags,
        if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
      },
      parser: CustomerOrder.fromJson,
    );
    _upsert(res.data);
    return res.data;
  }

  /// Adds or replaces an order in the reactive list (newest first).
  void upsert(CustomerOrder order) => _upsert(order);

  void _upsert(CustomerOrder order) {
    final index = orders.indexWhere((o) => o.orderId == order.orderId || o.id == order.id);
    if (index == -1) {
      orders.insert(0, order);
    } else {
      orders[index] = order;
    }
  }

  void clear() => orders.clear();
}
