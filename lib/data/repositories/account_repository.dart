import 'dart:async';

import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/core/services/realtime_service.dart';
import 'package:sipup_app/data/models/account_models.dart';

/// Bell notifications (all roles), help & support, legal pages, refunds and invoices.
class AccountRepository extends GetxService {
  static AccountRepository get to => Get.find<AccountRepository>();

  AccountRepository(this._api, this._realtime);
  final ApiProvider _api;
  final RealtimeService _realtime;

  // ---- Notifications ----
  final notifications = <AppNotification>[].obs;
  final unread = 0.obs;
  StreamSubscription<Map<String, dynamic>>? _live;

  @override
  void onInit() {
    super.onInit();
    // Live push from the server → list + badge.
    _live = _realtime.notifications.listen((json) {
      final n = AppNotification.fromJson(json);
      if (notifications.any((x) => x.id == n.id)) return;
      notifications.insert(0, n);
      unread.value += 1;
    });
  }

  Future<void> loadNotifications() async {
    final res = await _api.get(
      ApiEndpoints.notifications,
      parser: (json) {
        final m = json as Map;
        return (items: (m['items'] as List? ?? []).map(AppNotification.fromJson).toList(), unread: (m['unread'] as num?)?.toInt() ?? 0);
      },
    );
    notifications.assignAll(res.data.items);
    unread.value = res.data.unread;
  }

  Future<void> refreshUnread() async {
    try {
      final res = await _api.get(ApiEndpoints.notificationsUnread, parser: (json) => ((json as Map)['unread'] as num?)?.toInt() ?? 0);
      unread.value = res.data;
    } catch (_) {
      // badge is best effort
    }
  }

  Future<void> markRead(AppNotification n) async {
    if (n.isRead) return;
    final i = notifications.indexWhere((x) => x.id == n.id);
    if (i != -1) notifications[i] = n.read();
    if (unread.value > 0) unread.value -= 1;
    try {
      await _api.patch<dynamic>(ApiEndpoints.notificationRead(n.id));
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    notifications.assignAll(notifications.map((n) => n.read()).toList());
    unread.value = 0;
    await _api.post<dynamic>(ApiEndpoints.notificationsReadAll);
  }

  Future<void> clearAll() async {
    await _api.delete<dynamic>(ApiEndpoints.notifications);
    notifications.clear();
    unread.value = 0;
  }

  // ---- Help & support ----
  Future<HelpContent> help() async => (await _api.get(ApiEndpoints.help, parser: HelpContent.fromJson)).data;

  /// key: terms | privacy | supplier-terms | partner-terms
  Future<LegalDocument> legal(String key) async =>
      (await _api.get(ApiEndpoints.legal(key), parser: LegalDocument.fromJson)).data;

  Future<SupportTicket> submitQuery({required String subject, required String message, String? email, String? orderNo}) async {
    final res = await _api.post(
      ApiEndpoints.supportTickets,
      body: {
        'subject': subject,
        'message': message,
        if (email != null && email.isNotEmpty) 'email': email,
        if (orderNo != null && orderNo.isNotEmpty) 'orderNo': orderNo,
      },
      parser: SupportTicket.fromJson,
    );
    return res.data;
  }

  Future<List<SupportTicket>> myQueries() async {
    final res = await _api.get(
      ApiEndpoints.supportTickets,
      parser: (json) => (json as List? ?? []).map(SupportTicket.fromJson).toList(),
    );
    return res.data;
  }

  // ---- Payments: refunds & invoices ----
  Future<List<RefundRecord>> refunds() async {
    final res = await _api.get(ApiEndpoints.refunds, parser: (json) => (json as List? ?? []).map(RefundRecord.fromJson).toList());
    return res.data;
  }

  Future<List<InvoiceSummary>> invoices() async {
    final res = await _api.get(ApiEndpoints.invoices, parser: (json) => (json as List? ?? []).map(InvoiceSummary.fromJson).toList());
    return res.data;
  }

  Future<InvoiceDetail> invoice(String id) async =>
      (await _api.get(ApiEndpoints.invoice(id), parser: InvoiceDetail.fromJson)).data;

  void clear() {
    notifications.clear();
    unread.value = 0;
  }

  @override
  void onClose() {
    _live?.cancel();
    super.onClose();
  }
}
