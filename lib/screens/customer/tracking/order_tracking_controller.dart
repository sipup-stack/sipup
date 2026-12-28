import 'dart:async';

import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/common_components/order_timeline/order_timeline.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/realtime_service.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/json_utils.dart';
import 'package:sipup_app/core/utils/phone_launcher.dart';
import 'package:sipup_app/data/models/customer_order.dart';
import 'package:sipup_app/data/repositories/order_repository.dart';

/// Amazon / Flipkart-style order status (no map, no live location):
/// Order placed → Order confirmed → Ready for pickup → Delivery partner assigned
/// → Picked up → Out for delivery → Delivered. The API sends these 7 steps in
/// `tracker` (partner assignment can happen before or after packing).
///
/// Status changes arrive over Socket.IO (`order:status`); a light REST refresh
/// runs as a safety net while the socket is down.
class OrderTrackingController extends GetxController {
  final _orders = OrderRepository.to;
  final _realtime = RealtimeService.to;

  static const steps = [
    OrderStatus.placed,
    OrderStatus.confirmed,
    OrderStatus.packed,
    OrderStatus.pickedUp,
    OrderStatus.onTheWay,
    OrderStatus.delivered,
  ];

  final order = Rxn<CustomerOrder>();
  final loading = true.obs;

  final _subscriptions = <StreamSubscription<dynamic>>[];
  Timer? _poll;
  bool _leaving = false;

  String get orderId => order.value?.orderId ?? '';
  OrderStatus get status => order.value?.status ?? OrderStatus.placed;

  int get stepIndex {
    final s = status == OrderStatus.scheduled ? OrderStatus.placed : status;
    final i = steps.indexOf(s);
    return i == -1 ? 0 : i;
  }

  bool get isDelivered => status == OrderStatus.delivered;
  bool get isCancelled => status == OrderStatus.cancelled;
  bool get hasPartner => (order.value?.hasRider ?? false) || (order.value?.partnerAssigned ?? false);
  String? get riderName => order.value?.riderName;
  String? get riderVehicle => order.value?.riderVehicle;

  String get headline {
    switch (order.value?.paymentReview) {
      case 'waiting':
        return 'Checking your payment';
      case 'unpaid':
        return 'Payment pending';
      case 'rejected':
        return 'Payment not found';
    }
    switch (status) {
      case OrderStatus.placed:
      case OrderStatus.scheduled:
        return 'Order placed';
      case OrderStatus.confirmed:
        return hasPartner ? 'Delivery partner assigned' : 'Order confirmed';
      case OrderStatus.packed:
        return hasPartner ? 'Ready for pickup' : 'Packed · assigning a partner';
      case OrderStatus.pickedUp:
        return 'Picked up from the shop';
      case OrderStatus.onTheWay:
        return 'Out for delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Order cancelled';
      case OrderStatus.quoteInReview:
        return 'In review';
    }
  }

  /// What each tracker step says under its title (current / cancelled only).
  String _stepText(String key) {
    final o = order.value;
    final shop = o?.supplierName.isNotEmpty == true ? o!.supplierName : 'The shop';
    final rider = riderName ?? 'Your delivery partner';
    switch (key) {
      case 'placed':
        if (o?.paymentReview != null) return 'Waiting for your UPI payment to be confirmed.';
        return 'Payment received. SipUp is confirming your order.';
      case 'confirmed':
        return 'SipUp confirmed your order. $shop is packing it.';
      case 'packed':
        return hasPartner ? '$shop has packed your water.' : '$shop has packed your water. A delivery partner is being assigned.';
      case 'partnerAssigned':
        return '$rider${riderVehicle == null ? '' : ' ($riderVehicle)'} will deliver your order.';
      case 'pickedUp':
        return '$rider picked up your order from the shop.';
      case 'onTheWay':
        return '$rider is on the way. Keep your delivery code ready.';
      case 'delivered':
        return 'Enjoy your water!';
    }
    return '';
  }

  /// Rows for [OrderTimeline], with the time each step was reached.
  List<TimelineStep> get timeline {
    final tracker = order.value?.tracker;
    if (tracker != null && tracker.steps.isNotEmpty) return _trackerRows(tracker);
    return _legacyRows();
  }

  List<TimelineStep> _trackerRows(OrderTracker tracker) {
    final cancelled = isCancelled || tracker.isCancelled;
    final rows = <TimelineStep>[];
    for (final step in tracker.steps) {
      if (cancelled && !step.done) continue;
      final isCurrent = !cancelled && step.key == tracker.current;
      rows.add(TimelineStep(
        title: step.label,
        subtitle: isCurrent ? _stepText(step.key) : '',
        at: step.at,
        done: step.done,
        current: isCurrent,
      ));
    }
    if (cancelled) {
      rows.add(TimelineStep(
        title: 'Cancelled',
        subtitle: [
          if (tracker.cancelReason.isNotEmpty) tracker.cancelReason,
          if ((order.value?.refundAmount ?? 0) > 0) 'Your refund has started. It reaches your account in 5–7 working days.',
        ].join('\n'),
        at: tracker.cancelledAt,
        current: true,
      ));
    }
    return rows;
  }

  /// Older servers without `tracker`.
  List<TimelineStep> _legacyRows() {
    final o = order.value;
    final shop = o?.supplierName.isNotEmpty == true ? o!.supplierName : 'the shop';
    final rider = riderName ?? 'Your delivery partner';
    final current = stepIndex;
    final texts = <OrderStatus, (String, String)>{
      OrderStatus.placed: ('Ordered', 'Payment received. SipUp is checking a delivery partner near you.'),
      OrderStatus.confirmed: ('Confirmed', hasPartner ? '$rider${riderVehicle == null ? '' : ' ($riderVehicle)'} will deliver your order.' : 'A delivery partner is being assigned.'),
      OrderStatus.packed: ('Packed', '$shop has packed your water.'),
      OrderStatus.pickedUp: ('Picked up', '$rider picked up your order.'),
      OrderStatus.onTheWay: ('Out for delivery', '$rider is on the way. Keep your delivery code ready.'),
      OrderStatus.delivered: ('Delivered', 'Enjoy your water!'),
    };
    final rows = <TimelineStep>[];
    for (var i = 0; i < steps.length; i++) {
      final step = steps[i];
      final done = !isCancelled && i <= current;
      final reached = isCancelled ? (o?.reachedAt(step) != null) : done;
      if (isCancelled && !reached) continue;
      final (title, subtitle) = texts[step]!;
      rows.add(TimelineStep(
        title: title,
        subtitle: (i == current && !isCancelled) || isCancelled ? subtitle : '',
        at: o?.reachedAt(step),
        done: done || reached,
        current: !isCancelled && i == current,
      ));
    }
    if (isCancelled) {
      rows.add(TimelineStep(
        title: 'Cancelled',
        subtitle: 'Your refund has started. It reaches your account in 5–7 working days.',
        at: o?.reachedAt(OrderStatus.cancelled),
        current: true,
      ));
    }
    return rows;
  }

  @override
  void onInit() {
    super.onInit();
    final arg = Get.arguments;
    if (arg is CustomerOrder) order.value = arg;
    _start(arg is CustomerOrder ? arg.orderId : arg.toString());
  }

  Future<void> _start(String id) async {
    try {
      order.value = await _orders.fetchOrder(order.value?.orderId ?? id);
      _orders.upsert(order.value!);
    } on ApiException catch (e) {
      if (order.value == null) AppSnackbar.error('Order not found', e.message);
    }
    loading.value = false;
    if (order.value != null && !isDelivered && !isCancelled) _startLive();
  }

  Future<void> refreshOrder() async {
    if (orderId.isEmpty) return;
    final wasOpen = !isDelivered;
    try {
      order.value = await _orders.fetchOrder(orderId);
      _orders.upsert(order.value!);
      if (wasOpen) _checkDelivered(); // not when re-reading an old order
    } on ApiException catch (_) {
      // keep the last known status
    }
  }

  void _startLive() {
    final id = orderId;
    _realtime.watchOrder(id);
    _subscriptions.add(_realtime.statuses.where((e) => e.orderId == id).listen((event) async {
      final current = order.value;
      if (current == null) return;
      final next = Json.enumByName(OrderStatus.values, event.status, current.status);
      order.value = current.copyWith(status: next, apiStatus: event.apiStatus);
      // Partner name / times change: read the full order.
      await refreshOrder();
    }));
    _poll = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!_realtime.isConnected.value) refreshOrder();
    });
  }

  void _checkDelivered() {
    if (!isDelivered || _leaving) return;
    _leaving = true;
    _stopLive();
    Get.offNamed(Routes.rateOrder, arguments: order.value);
  }

  void _stopLive() {
    _poll?.cancel();
    for (final s in _subscriptions) {
      s.cancel();
    }
    _subscriptions.clear();
    if (orderId.isNotEmpty) _realtime.unwatchOrder(orderId);
  }

  void callRider() => PhoneLauncher.call(order.value?.riderMobile, who: riderName ?? 'the delivery partner');

  void needHelp() => Get.toNamed(Routes.helpSupport, arguments: order.value?.id);

  @override
  void onClose() {
    _stopLive();
    super.onClose();
  }
}
