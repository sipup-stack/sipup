import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import 'package:sipup_app/core/network/api_config.dart';
import 'package:sipup_app/core/utils/json_utils.dart';
import 'package:sipup_app/data/models/partner_models.dart';

/// `order:status` push from the server.
class OrderStatusEvent {
  final String orderId;
  final String orderNo;
  final String status; // customer-app enum name (pickedUp, delivered…)
  final String apiStatus; // raw API status (picked_up, delivered…)

  const OrderStatusEvent(this.orderId, this.orderNo, this.status, this.apiStatus);
}

/// `delivery:request_closed`: the popup must go (taken by another partner / cancelled).
class RequestClosedEvent {
  final String orderId;
  final String orderNo;
  final String reason; // taken | cancelled

  const RequestClosedEvent(this.orderId, this.orderNo, this.reason);
}

/// Socket.IO connection for live order status, delivery requests and the bell.
/// No live GPS tracking (delivery is address + pincode based).
///
/// One socket per login (token in the handshake). Screens call [watchOrder]
/// and listen to [statuses]; rooms are re-joined after a reconnect. If the
/// socket is down, screens still work with REST refreshes.
class RealtimeService extends GetxService {
  static RealtimeService get to => Get.find<RealtimeService>();

  io.Socket? _socket;
  final _watched = <String>{};
  final isConnected = false.obs;

  final _statuses = StreamController<OrderStatusEvent>.broadcast();
  final _requests = StreamController<DeliveryRequest>.broadcast();
  final _requestClosed = StreamController<RequestClosedEvent>.broadcast();
  final _notifications = StreamController<Map<String, dynamic>>.broadcast();

  Stream<OrderStatusEvent> get statuses => _statuses.stream;

  /// `delivery:request`: SipUp sent this partner a delivery request (popup).
  Stream<DeliveryRequest> get deliveryRequests => _requests.stream;

  /// `delivery:request_closed`: remove the popup.
  Stream<RequestClosedEvent> get requestClosed => _requestClosed.stream;

  /// `notification:new` – bell icon badge and list.
  Stream<Map<String, dynamic>> get notifications => _notifications.stream;

  void connect(String token) {
    disconnect();
    final socket = io.io(
      ApiConfig.baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .disableAutoConnect()
          .enableForceNew()
          .build(),
    );

    socket.onConnect((_) {
      isConnected.value = true;
      for (final id in _watched) {
        socket.emit('track:join', {'orderId': id});
      }
    });
    socket.onDisconnect((_) => isConnected.value = false);
    socket.onConnectError((error) {
      isConnected.value = false;
      if (kDebugMode) debugPrint('Realtime connect error: $error');
    });

    socket.on('order:status', (data) {
      final j = Json.map(data);
      _statuses.add(OrderStatusEvent(
        Json.string(j['orderId']),
        Json.string(j['orderNo']),
        Json.string(j['status']),
        Json.string(j['apiStatus']),
      ));
    });
    socket.on('delivery:request', (data) => _requests.add(DeliveryRequest.fromJson(data)));
    socket.on('delivery:request_closed', (data) {
      final j = Json.map(data);
      _requestClosed.add(RequestClosedEvent(Json.string(j['orderId']), Json.string(j['orderNo']), Json.string(j['reason'])));
    });
    socket.on('notification:new', (data) => _notifications.add(Json.map(data)));

    _socket = socket..connect();
  }

  /// Start receiving status changes for an order (customer, supplier or partner).
  void watchOrder(String orderId) {
    if (orderId.isEmpty) return;
    _watched.add(orderId);
    if (_socket?.connected ?? false) _socket!.emit('track:join', {'orderId': orderId});
  }

  void unwatchOrder(String orderId) {
    _watched.remove(orderId);
    if (_socket?.connected ?? false) _socket!.emit('track:leave', {'orderId': orderId});
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
    _watched.clear();
    isConnected.value = false;
  }

  @override
  void onClose() {
    disconnect();
    _statuses.close();
    _requests.close();
    _requestClosed.close();
    _notifications.close();
    super.onClose();
  }
}
