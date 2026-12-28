import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/customer_order.dart';
import 'package:sipup_app/data/repositories/order_repository.dart';

/// My Orders: Active (not delivered yet) and Past orders (subscription
/// deliveries live on the Subscription tab).
class MyOrdersController extends GetxController {
  final _orders = OrderRepository.to;

  static const tabs = ['Active', 'Past'];

  final state = ViewState.loading.obs;
  final errorMessage = ''.obs;
  final tabIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (_orders.orders.isEmpty) state.value = ViewState.loading;
    try {
      await _orders.fetchOrders();
      state.value = ViewState.success;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      state.value = ViewState.error;
    }
  }

  bool _typeOk(CustomerOrder o) => o.type != OrderType.subscription;

  /// Orders of the selected tab + type (reactive: reads the repository list).
  List<CustomerOrder> get visible {
    final active = tabIndex.value == 0;
    return _orders.orders.where((o) => o.isActive == active && _typeOk(o)).toList();
  }

  int countFor(int tab) => _orders.orders.where((o) => o.isActive == (tab == 0) && o.type != OrderType.subscription).length;

  String get emptyTitle => tabIndex.value == 0 ? 'No active orders' : 'No past orders yet';
}
