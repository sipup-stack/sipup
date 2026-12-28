import 'dart:async';

import 'package:get/get.dart';

import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/push_service.dart';
import 'package:sipup_app/core/services/realtime_service.dart';
import 'package:sipup_app/core/utils/app_dialogs.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/partner_models.dart';
import 'package:sipup_app/data/repositories/partner_repository.dart';
import 'package:sipup_app/screens/partner/widgets/delivery_request_sheet.dart';

/// Delivery Partner home: online toggle, delivery requests (Ola-style popup
/// with Accept / Reject), my orders and the active delivery.
///
/// No GPS: SipUp admin sends a request to the partners whose home pincode is
/// the customer's pincode. Requests arrive by socket (`delivery:request`), by
/// push (app closed) and by a light poll as a safety net.
///
/// Lives as long as the partner shell, so requests pop up on every tab.
class PartnerHomeController extends GetxController {
  final repo = PartnerRepository.to;
  final _realtime = RealtimeService.to;

  final state = ViewState.loading.obs;
  final errorMessage = ''.obs;
  final isToggling = false.obs;
  final todayEarning = 0.obs;
  final todayDeliveries = 0.obs;

  /// orderId being accepted / rejected (spinner on the list card).
  final busyRequest = ''.obs;

  final _subs = <StreamSubscription<dynamic>>[];
  Timer? _poll;

  /// The popup currently on screen (one at a time).
  String? _showingId;
  bool _popupOpen = false;

  bool get isOnline => repo.isOnline;
  PartnerOrder? get active => repo.active.value;
  String get homePincode => repo.profile.value?.homePincode ?? '';

  @override
  void onInit() {
    super.onInit();
    load();
    _subs.add(_realtime.deliveryRequests.listen(_onRequest));
    _subs.add(_realtime.requestClosed.listen(_onRequestClosed));
    // Order changed by admin / shop (e.g. packed, reassigned).
    _subs.add(_realtime.statuses.listen((_) => _refreshOrders()));
    if (Get.isRegistered<PushService>()) {
      _subs.add(PushService.to.events.listen(_onPush));
      final launch = PushService.to.launchData;
      if (launch != null) {
        PushService.to.launchData = null;
        _onPush(launch);
      }
    }
  }

  Future<void> load() async {
    if (repo.profile.value == null) state.value = ViewState.loading;
    try {
      await repo.fetchProfile();
      await Future.wait([repo.fetchActive(), repo.fetchAssigned(), _loadToday()]);
      state.value = ViewState.success;
      if (isOnline) _startOnlineWork();
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      state.value = ViewState.error;
    }
  }

  Future<void> refreshData() => load();

  Future<void> _loadToday() async {
    final earnings = await repo.earnings();
    todayEarning.value = earnings.today.amount;
    todayDeliveries.value = earnings.today.deliveries;
  }

  // ---------------------------------------------------------------------------
  // Online / offline
  // ---------------------------------------------------------------------------

  Future<void> toggleOnline(bool online) async {
    if (isToggling.value) return;
    if (!online && active != null) {
      AppSnackbar.info('Delivery in progress', 'Finish your current delivery before going offline.');
      return;
    }
    if (online && homePincode.isEmpty) {
      AppSnackbar.error('Add your pincode', 'Set your home pincode in Account so SipUp can send you requests.');
      return;
    }
    isToggling.value = true;
    try {
      if (online) {
        await repo.setOnline(true);
        _startOnlineWork();
        AppSnackbar.success('You are online', 'You will get delivery requests for pincode $homePincode.');
      } else {
        final ok = await AppDialogs.confirm(
          title: 'Go offline?',
          message: 'You will stop getting new delivery requests.',
          confirmText: 'Go offline',
        );
        if (!ok) return;
        await repo.setOnline(false);
        _stopOnlineWork();
        AppSnackbar.info('You are offline', 'Go online again whenever you are ready.');
      }
    } on ApiException catch (e) {
      AppSnackbar.error('Could not update status', e.message);
    } finally {
      isToggling.value = false;
    }
  }

  void _startOnlineWork() {
    _checkRequests();
    _poll?.cancel();
    // Safety net when the socket is down (push covers a closed app).
    _poll = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!_realtime.isConnected.value) {
        _checkRequests();
        _refreshOrders();
      }
    });
  }

  void _stopOnlineWork() {
    _poll?.cancel();
    _poll = null;
  }

  // ---------------------------------------------------------------------------
  // Delivery requests
  // ---------------------------------------------------------------------------

  void _onRequest(DeliveryRequest r) {
    if (r.orderId.isEmpty) return;
    repo.addRequest(r);
    _showNext();
  }

  void _onRequestClosed(RequestClosedEvent e) {
    repo.dropRequest(e.orderId);
    if (Get.isRegistered<PushService>()) PushService.to.stopRing(e.orderId);
    if (_showingId == e.orderId && _popupOpen && (Get.isBottomSheetOpen ?? false)) {
      Get.back<void>();
      AppSnackbar.info(
        e.reason == 'cancelled' ? 'Request withdrawn' : 'Order taken',
        e.reason == 'cancelled' ? 'Order #${e.orderNo} is no longer available.' : 'Another partner accepted order #${e.orderNo}.',
      );
    }
  }

  void _onPush(Map<String, String> data) {
    if (data['kind'] == 'delivery_request') _checkRequests();
  }

  Future<void> _checkRequests() async {
    try {
      await repo.fetchRequests();
      _showNext();
    } on ApiException catch (_) {
      // try again on the next event / poll
    }
  }

  /// Shows the newest open request (one popup at a time).
  Future<void> _showNext() async {
    if (_popupOpen) return;
    final now = DateTime.now();
    repo.requests.removeWhere((r) => r.secondsLeft(now) <= 0);
    if (repo.requests.isEmpty) return;
    final r = repo.requests.first;
    _popupOpen = true;
    _showingId = r.orderId;
    if (Get.isRegistered<PushService>()) PushService.to.ringForRequest(r);
    final answer = await DeliveryRequestSheet.show(r, queued: repo.requests.length - 1);
    if (Get.isRegistered<PushService>()) PushService.to.stopRing(r.orderId);
    _popupOpen = false;
    _showingId = null;
    switch (answer) {
      case RequestAnswer.accept:
        await accept(r);
      case RequestAnswer.reject:
        await reject(r);
      case RequestAnswer.timeout:
        repo.dropRequest(r.orderId);
    }
    if (repo.requests.isNotEmpty) _showNext();
  }

  Future<void> accept(DeliveryRequest r) async {
    busyRequest.value = r.orderId;
    try {
      final order = await repo.acceptRequest(r.orderId);
      await repo.fetchActive();
      AppSnackbar.success('Order accepted', 'Order #${order.id}: go to ${order.pickup?.name ?? 'the shop'} for pickup.');
    } on ApiException catch (e) {
      AppSnackbar.error('Could not accept', e.message);
    } finally {
      busyRequest.value = '';
    }
  }

  Future<void> reject(DeliveryRequest r) async {
    busyRequest.value = r.orderId;
    try {
      await repo.declineRequest(r.orderId);
    } on ApiException catch (_) {
      // Already gone on the server: nothing to do.
    } finally {
      busyRequest.value = '';
    }
  }

  /// "View" on a request card in the list (e.g. after the popup timed out).
  void openRequest(DeliveryRequest r) {
    repo.requests.removeWhere((e) => e.orderId == r.orderId);
    repo.requests.insert(0, r);
    _showNext();
  }

  // ---------------------------------------------------------------------------
  // My orders
  // ---------------------------------------------------------------------------

  Future<void> _refreshOrders() async {
    try {
      await Future.wait([repo.fetchAssigned(), repo.fetchActive()]);
    } on ApiException catch (_) {
      // Keep the last list; pull-to-refresh can retry.
    }
  }

  void openDelivery() => Get.toNamed(Routes.partnerDelivery);

  /// Called by the delivery screen after a drop.
  Future<void> onDelivered() async {
    try {
      await _loadToday();
    } on ApiException catch (_) {}
    await _refreshOrders();
  }

  @override
  void onClose() {
    _stopOnlineWork();
    for (final s in _subs) {
      s.cancel();
    }
    super.onClose();
  }
}
