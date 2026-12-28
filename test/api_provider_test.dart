// ApiProvider: envelope unwrapping, token header, error mapping and 401 handling.
// Uses a fake Dio adapter, so no server is needed.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sipup_app/core/network/api_provider.dart';
import 'package:sipup_app/core/storage/local_storage_service.dart';

/// Returns [status] + [body] for every request and remembers the last one.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.status, this.body);

  final int status;
  final Object? body;
  RequestOptions? last;
  bool failConnection = false;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    last = options;
    if (failConnection) {
      throw DioException.connectionError(requestOptions: options, reason: 'offline');
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<(ApiProvider, _FakeAdapter)> _provider(int status, Object? body, {String? token}) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  final storage = await LocalStorageService().init();
  if (token != null) {
    await storage.saveSession(token: token, userId: 'u1', role: 'customer', mobile: '9876543210');
  }
  final adapter = _FakeAdapter(status, body);
  final dio = Dio()..httpClientAdapter = adapter;
  return (ApiProvider(storage: storage, dio: dio), adapter);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('unwraps data and message, parses with the given parser', () async {
    final (api, _) = await _provider(200, {
      'success': true,
      'message': 'OTP sent',
      'data': {'otp': '1234'},
    });
    final res = await api.post(ApiEndpoints.sendOtp, body: {'mobile': '9876543210'}, parser: (j) => (j as Map)['otp'] as String);
    expect(res.data, '1234');
    expect(res.message, 'OTP sent');
  });

  test('adds the bearer token from storage', () async {
    final (api, adapter) = await _provider(200, {'success': true, 'data': null}, token: 'abc');
    await api.get<dynamic>(ApiEndpoints.me);
    expect(adapter.last!.headers['Authorization'], 'Bearer abc');
  });

  test('400 → ApiException with the server message', () async {
    final (api, _) = await _provider(400, {'success': false, 'message': 'Wrong delivery code'});
    expect(
      () => api.post<dynamic>(ApiEndpoints.partnerOrderAction('x', 'deliver')),
      throwsA(isA<ApiException>()
          .having((e) => e.message, 'message', 'Wrong delivery code')
          .having((e) => e.type, 'type', ApiErrorType.validation)),
    );
  });

  test('500 hides server internals', () async {
    final (api, _) = await _provider(500, {'success': false, 'message': 'TypeError: x is undefined'});
    try {
      await api.get<dynamic>(ApiEndpoints.home);
      fail('should throw');
    } on ApiException catch (e) {
      expect(e.type, ApiErrorType.server);
      expect(e.message.contains('TypeError'), isFalse);
    }
  });

  test('401 with a token calls onUnauthorized once', () async {
    final (api, _) = await _provider(401, {'success': false, 'message': 'Session expired'}, token: 'old');
    var calls = 0;
    api.onUnauthorized = () async => calls++;
    await expectLater(api.get<dynamic>(ApiEndpoints.orders), throwsA(isA<ApiException>()));
    expect(calls, 1);
  });

  test('no connection → noInternet', () async {
    final (api, adapter) = await _provider(200, {});
    adapter.failConnection = true;
    expect(
      () => api.get<dynamic>(ApiEndpoints.home),
      throwsA(isA<ApiException>().having((e) => e.type, 'type', ApiErrorType.noInternet)),
    );
  });

  test('LocalStorageService keeps recent searches unique and capped', () async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final storage = await LocalStorageService().init();
    for (var i = 0; i < 12; i++) {
      await storage.addRecentSearch('bisleri $i');
    }
    await storage.addRecentSearch('BISLERI 11');
    expect(storage.recentSearches.length, LocalStorageService.maxRecentSearches);
    expect(storage.recentSearches.first, 'BISLERI 11');
    await storage.clearSession();
    expect(storage.recentSearches, isEmpty);
    expect(storage.hasSession, isFalse);
  });
}
