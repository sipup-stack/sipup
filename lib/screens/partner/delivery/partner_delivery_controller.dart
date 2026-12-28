import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/realtime_service.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/phone_launcher.dart';
import 'package:sipup_app/data/models/partner_models.dart';
import 'package:sipup_app/data/repositories/partner_repository.dart';
import 'package:sipup_app/screens/partner/home/partner_home_controller.dart';

/// Active delivery (no maps, no GPS): shop (pickup) → customer (drop) →
/// delivery code. The partner finds the door by address, pincode, landmark
/// and a phone call (call shop / call customer).
class PartnerDeliveryController extends GetxController {
  final repo = PartnerRepository.to;
  final home = Get.find<PartnerHomeController>();
  final _realtime = RealtimeService.to;

  final codeController = TextEditingController();
  final isBusy = false.obs;

  StreamSubscription<OrderStatusEvent>? _live;
  Timer? _poll;
  String? _watching;
  Worker? _activeWorker;

  PartnerOrder? get order => repo.active.value;

  /// Which stop is next: shop until picked up, then the customer.
  bool get goingToCustomer => order?.status.isWithPartner ?? false;

  String get nextAddress {
    final o = order;
    if (o == null) return '';
    return goingToCustomer ? o.drop.address : (o.pickup?.address ?? '');
  }

  @override
  void onInit() {
    super.onInit();
    _watch();
    _live = _realtime.statuses.listen((event) {
      if (event.orderId == order?.orderId) _refresh();
    });
    // Waiting for the shop to pack: re-check if the socket is down.
    _poll = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!_realtime.isConnected.value) _refresh();
    });
    _activeWorker = ever(repo.active, (_) => _watch());
  }

  void _watch() {
    final id = order?.orderId;
    if (id == null || id == _watching) return;
    if (_watching != null) _realtime.unwatchOrder(_watching!);
    _watching = id;
    _realtime.watchOrder(id);
  }

  Future<void> _refresh() async {
    try {
      await repo.fetchActive();
    } on ApiException catch (_) {}
  }

  Future<void> pickup() => _run(() async {
        await repo.pickup(order!);
        AppSnackbar.success('Picked up', 'Now head to ${order?.drop.name ?? 'the customer'}.');
      });

  Future<void> startTrip() => _run(() async {
        await repo.startTrip(order!);
        AppSnackbar.info('Out for delivery', 'The customer has been told you are on the way.');
      });

  Future<void> deliver() async {
    final code = codeController.text.trim();
    if (code.length != 4) {
      AppSnackbar.error('Delivery code', 'Ask the customer for the 4-digit code.');
      return;
    }
    final current = order;
    if (current == null) return;
    await _run(() async {
      final result = await repo.deliver(current, code);
      codeController.clear();
      await home.onDelivered();
      await AppDialogs.info(title: 'Delivered! 🎉', message: result.message);
      Get.back<void>();
    });
  }

  void callCustomer() => PhoneLauncher.call(order?.drop.mobile, who: order?.drop.name ?? 'the customer');

  void callShop() => PhoneLauncher.call(order?.pickup?.mobile, who: order?.pickup?.name ?? 'the shop');

  Future<void> _run(Future<void> Function() action) async {
    if (isBusy.value || order == null) return;
    isBusy.value = true;
    try {
      await action();
    } on ApiException catch (e) {
      AppSnackbar.error('Could not update', e.message);
      await _refresh();
    } finally {
      isBusy.value = false;
    }
  }

  @override
  void onClose() {
    _live?.cancel();
    _poll?.cancel();
    _activeWorker?.dispose();
    if (_watching != null) _realtime.unwatchOrder(_watching!);
    codeController.dispose();
    super.onClose();
  }
}
