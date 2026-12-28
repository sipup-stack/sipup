import 'dart:async';

import 'package:get/get.dart';

import 'package:sipup_app/common_components/order_timeline/order_timeline.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/realtime_service.dart';
import 'package:sipup_app/core/utils/phone_launcher.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/supplier_models.dart';
import 'package:sipup_app/data/models/tracking_models.dart';
import 'package:sipup_app/data/repositories/supplier_repository.dart';

/// Supplier: status of one order (timeline, no map), the assigned delivery
/// partner and call buttons. Live status over Socket.IO (`order:status`).
class SupplierOrderTrackingController extends GetxController {
  final _repo = SupplierRepository.to;
  final _realtime = RealtimeService.to;

  late final SupplierOrder order;
  final state = ViewState.loading.obs;
  final errorMessage = ''.obs;
  final tracking = Rxn<OrderTracking>();

  final _subscriptions = <StreamSubscription<dynamic>>[];

  static const _steps = [
    ('accepted', 'Confirmed by SipUp', 'Pack the order and tap "Ready for pickup".'),
    ('ready_for_pickup', 'Packed', 'The delivery partner is coming to your shop.'),
    ('picked_up', 'Picked up', 'The partner has collected the order.'),
    ('on_the_way', 'Out for delivery', 'On the way to the customer.'),
    ('delivered', 'Delivered', 'Earnings added to your statement.'),
  ];

  List<TimelineStep> get timeline {
    final api = tracking.value?.apiStatus ?? 'accepted';
    final current = _steps.indexWhere((s) => s.$1 == api);
    return [
      for (var i = 0; i < _steps.length; i++)
        TimelineStep(
          title: _steps[i].$2,
          subtitle: i == current ? _steps[i].$3 : '',
          done: current >= 0 && i <= current,
          current: i == current,
        ),
    ];
  }

  @override
  void onInit() {
    super.onInit();
    order = Get.arguments as SupplierOrder;
    load();
    _realtime.watchOrder(order.orderId);
    _subscriptions.add(_realtime.statuses.where((e) => e.orderId == order.orderId).listen((event) {
        final t = tracking.value;
        if (t != null) tracking.value = t.copyWith(status: event.status, apiStatus: event.apiStatus);
        load(); // partner name may change
      }));
  }

  Future<void> load() async {
    try {
      tracking.value = await _repo.tracking(order);
      state.value = ViewState.success;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      state.value = ViewState.error;
    }
  }

  String get statusLabel {
    switch (tracking.value?.apiStatus) {
      case 'ready_for_pickup':
        return 'Partner is coming to your shop';
      case 'picked_up':
      case 'on_the_way':
        return 'On the way to the customer';
      case 'delivered':
        return 'Delivered';
      default:
        return 'Confirmed by SipUp: please pack it';
    }
  }

  String get partnerLine {
    final t = tracking.value;
    return [t?.partnerName, t?.partnerVehicle].whereType<String>().join(' · ');
  }

  void callPartner() => PhoneLauncher.call(tracking.value?.partnerMobile, who: 'the delivery partner');

  void callCustomer() => PhoneLauncher.call(order.customerMobile, who: order.customerName);

  @override
  void onClose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _realtime.unwatchOrder(order.orderId);
    super.onClose();
  }
}
