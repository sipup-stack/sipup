import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/data/models/partner_models.dart';

/// Push notifications.
///
/// * Firebase Cloud Messaging: alerts when the app is in the background or
///   closed (delivery request for partners, order updates for everyone).
///   Optional: the Firebase keys come from `--dart-define` (see README). Without
///   them the app works as before with in-app (Socket.IO) alerts only.
/// * Local notifications: the ringing "New delivery" alert for partners
///   (own channel + sound, shows over the lock screen) while the app is open.
class PushService extends GetxService {
  static PushService get to => Get.find<PushService>();

  // flutter run --dart-define=FIREBASE_API_KEY=... (Firebase console → Project settings → Android app)
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  static bool get firebaseConfigured =>
      _apiKey.isNotEmpty && _appId.isNotEmpty && _senderId.isNotEmpty && _projectId.isNotEmpty;

  static const requestChannelId = 'delivery_requests';
  static const generalChannelId = 'sipup_general';

  final _local = FlutterLocalNotificationsPlugin();
  bool _firebaseReady = false;
  String? _token;
  StreamSubscription<String>? _tokenRefresh;

  /// Push data (`kind`, `orderId`, …) from a foreground message or a tapped
  /// notification. The partner home listens for `kind == delivery_request`.
  final _events = StreamController<Map<String, String>>.broadcast();
  Stream<Map<String, String>> get events => _events.stream;

  /// Data of the notification that opened the app (read once by the first screen).
  Map<String, String>? launchData;

  bool get _isMobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<PushService> init() async {
    if (!_isMobile) return this;
    try {
      await _initLocal();
    } catch (e) {
      if (kDebugMode) debugPrint('Local notifications off: $e');
    }
    if (!firebaseConfigured) {
      if (kDebugMode) debugPrint('Push: Firebase keys not set (--dart-define). In-app alerts only.');
      return this;
    }
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(apiKey: _apiKey, appId: _appId, messagingSenderId: _senderId, projectId: _projectId),
      );
      _firebaseReady = true;
      FirebaseMessaging.onMessage.listen((m) => _events.add(_data(m)));
      FirebaseMessaging.onMessageOpenedApp.listen((m) => _events.add(_data(m)));
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) launchData = _data(initial);
    } catch (e) {
      if (kDebugMode) debugPrint('Push: Firebase init failed: $e');
    }
    return this;
  }

  Future<void> _initLocal() async {
    await _local.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(requestAlertPermission: false, requestSoundPermission: false, requestBadgePermission: false),
      ),
      onDidReceiveNotificationResponse: (r) => _events.add(_payload(r.payload)),
    );
    final android = _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      requestChannelId,
      'Delivery requests',
      description: 'New delivery requests for delivery partners (rings)',
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('delivery_request'),
      enableVibration: true,
    ));
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      generalChannelId,
      'SipUp updates',
      description: 'Order status, payments and account updates',
      importance: Importance.high,
    ));
    final launch = await _local.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) launchData = _payload(launch!.notificationResponse?.payload);
  }

  /// After login: ask permission and send this phone's token to the API
  /// (saved for the role you logged in as).
  Future<void> registerDevice() async {
    if (!_isMobile) return;
    final android = _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    try {
      await android?.requestNotificationsPermission();
    } catch (_) {}
    if (!_firebaseReady) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      _token = await messaging.getToken();
      if (_token != null) await _sendToken(_token!);
      _tokenRefresh?.cancel();
      _tokenRefresh = messaging.onTokenRefresh.listen((t) {
        _token = t;
        _sendToken(t);
      });
    } catch (e) {
      if (kDebugMode) debugPrint('Push: token not saved: $e');
    }
  }

  Future<void> _sendToken(String token) async {
    try {
      await ApiProvider.to.post<dynamic>(ApiEndpoints.pushToken, body: {'token': token, 'platform': Platform.isIOS ? 'ios' : 'android'});
    } catch (_) {
      // Next app start tries again.
    }
  }

  /// Before logout: stop pushes to this phone for this account.
  Future<void> unregisterDevice() async {
    _tokenRefresh?.cancel();
    _tokenRefresh = null;
    final token = _token;
    if (token == null) return;
    try {
      await ApiProvider.to.delete<dynamic>(ApiEndpoints.pushToken, body: {'token': token});
    } catch (_) {}
    _token = null;
  }

  // ---------------------------------------------------------------------------
  // Delivery-request ring (partner app open or in the background)
  // ---------------------------------------------------------------------------

  static int _idFor(String orderId) => orderId.hashCode & 0x7fffffff;

  Future<void> ringForRequest(DeliveryRequest r) async {
    if (!_isMobile) return;
    try {
      await _local.show(
        _idFor(r.orderId),
        'New delivery · ₹${r.earning}',
        '${r.shopName.isEmpty ? 'Shop' : r.shopName} → ${r.dropArea.isEmpty ? 'Customer' : r.dropArea} (${r.dropPincode})',
        NotificationDetails(
          android: AndroidNotificationDetails(
            requestChannelId,
            'Delivery requests',
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.call,
            fullScreenIntent: true,
            playSound: true,
            sound: const RawResourceAndroidNotificationSound('delivery_request'),
            timeoutAfter: r.secondsLeft() * 1000,
            autoCancel: true,
          ),
          iOS: const DarwinNotificationDetails(presentSound: true, interruptionLevel: InterruptionLevel.timeSensitive),
        ),
        payload: jsonEncode({'kind': 'delivery_request', 'orderId': r.orderId}),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Ring failed: $e');
    }
  }

  Future<void> stopRing(String orderId) async {
    try {
      await _local.cancel(_idFor(orderId));
    } catch (_) {}
  }

  Map<String, String> _data(RemoteMessage m) => {
        ...m.data.map((k, v) => MapEntry(k, v.toString())),
        if (m.notification?.title != null && !m.data.containsKey('title')) 'title': m.notification!.title!,
        if (m.notification?.body != null && !m.data.containsKey('body')) 'body': m.notification!.body!,
      };

  Map<String, String> _payload(String? payload) {
    if (payload == null || payload.isEmpty) return const {};
    try {
      final m = jsonDecode(payload);
      return m is Map ? m.map((k, v) => MapEntry(k.toString(), v.toString())) : const {};
    } catch (_) {
      return const {};
    }
  }

  @override
  void onClose() {
    _tokenRefresh?.cancel();
    _events.close();
    super.onClose();
  }
}
