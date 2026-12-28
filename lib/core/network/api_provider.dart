import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide FormData, MultipartFile, Response;

import 'package:sipup_app/core/network/api_config.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/storage/local_storage_service.dart';

export 'package:sipup_app/core/network/api_endpoints.dart';
export 'package:sipup_app/core/network/api_exception.dart';

/// Parsed `{ success, message, data }` envelope returned by every SipUp API.
class ApiResponse<T> {
  final T data;
  final String message;

  const ApiResponse({required this.data, required this.message});
}

/// Turns the raw `data` JSON into a typed model.
typedef JsonParser<T> = T Function(dynamic json);

/// A file to upload in a multipart request.
class UploadFile {
  final String path;
  final String? fileName;

  const UploadFile(this.path, {this.fileName});
}

/// The one HTTP client of the app (Dio).
///
/// * Adds `Authorization: Bearer <token>` from [LocalStorageService].
/// * Unwraps `{ success, message, data }` and parses `data` with [JsonParser].
/// * Converts every failure (no internet, timeout, 4xx, 5xx) into [ApiException].
/// * On 401 calls [onUnauthorized] once, so the session layer can log out.
///
/// Repositories call this; controllers never touch Dio.
class ApiProvider extends GetxService {
  static ApiProvider get to => Get.find<ApiProvider>();

  ApiProvider({required LocalStorageService storage, Dio? dio})
      : _storage = storage,
        _dio = dio ?? Dio() {
    _dio.options = BaseOptions(
      baseUrl: ApiConfig.apiUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      sendTimeout: ApiConfig.sendTimeout,
      headers: {'Accept': 'application/json'},
      responseType: ResponseType.json,
    );
    _dio.interceptors.add(
      InterceptorsWrapper(onRequest: _attachToken, onError: _handleError),
    );
    if (kDebugMode) {
      _dio.interceptors.add(
        LogInterceptor(requestBody: true, responseBody: true, logPrint: (o) => debugPrint('$o')),
      );
    }
  }

  final LocalStorageService _storage;
  final Dio _dio;

  /// Set by SessionService: clears the session and opens login.
  Future<void> Function()? onUnauthorized;
  bool _handlingUnauthorized = false;

  // ---------------------------------------------------------------------------
  // Interceptors
  // ---------------------------------------------------------------------------

  void _attachToken(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _storage.token;
    if (token != null && token.isNotEmpty && options.extra['skipAuth'] != true) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  Future<void> _handleError(DioException error, ErrorInterceptorHandler handler) async {
    final hadToken = error.requestOptions.headers.containsKey('Authorization');
    if (error.response?.statusCode == 401 && hadToken && !_handlingUnauthorized) {
      _handlingUnauthorized = true;
      try {
        await onUnauthorized?.call();
      } finally {
        _handlingUnauthorized = false;
      }
    }
    handler.next(error);
  }

  // ---------------------------------------------------------------------------
  // HTTP methods
  // ---------------------------------------------------------------------------

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? query,
    JsonParser<T>? parser,
    Map<String, String>? headers,
    CancelToken? cancelToken,
  }) =>
      _send(
        () => _dio.get<dynamic>(
          path,
          queryParameters: _clean(query),
          options: Options(headers: headers),
          cancelToken: cancelToken,
        ),
        parser,
      );

  Future<ApiResponse<T>> post<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    JsonParser<T>? parser,
    Map<String, String>? headers,
    CancelToken? cancelToken,
  }) =>
      _send(
        () => _dio.post<dynamic>(
          path,
          data: body,
          queryParameters: _clean(query),
          options: Options(headers: headers),
          cancelToken: cancelToken,
        ),
        parser,
      );

  Future<ApiResponse<T>> put<T>(
    String path, {
    Object? body,
    JsonParser<T>? parser,
    Map<String, String>? headers,
  }) =>
      _send(() => _dio.put<dynamic>(path, data: body, options: Options(headers: headers)), parser);

  Future<ApiResponse<T>> patch<T>(
    String path, {
    Object? body,
    JsonParser<T>? parser,
    Map<String, String>? headers,
  }) =>
      _send(() => _dio.patch<dynamic>(path, data: body, options: Options(headers: headers)), parser);

  Future<ApiResponse<T>> delete<T>(
    String path, {
    Object? body,
    JsonParser<T>? parser,
    Map<String, String>? headers,
  }) =>
      _send(() => _dio.delete<dynamic>(path, data: body, options: Options(headers: headers)), parser);

  /// Multipart / FormData request for images and documents.
  ///
  /// [fields] are sent as text (nested maps/lists must be JSON-encoded by the caller),
  /// [files] map a form field name to a file on the device. Null values are skipped.
  /// Several files under one field: suffix the keys with `#n` ("images#0", "images#1").
  Future<ApiResponse<T>> multipart<T>(
    String path, {
    Map<String, Object?> fields = const {},
    Map<String, UploadFile?> files = const {},
    String method = 'POST',
    JsonParser<T>? parser,
    ProgressCallback? onSendProgress,
  }) async {
    final form = FormData();
    fields.forEach((key, value) {
      if (value != null) form.fields.add(MapEntry(key, value.toString()));
    });
    for (final entry in files.entries) {
      final file = entry.value;
      if (file == null || file.path.isEmpty) continue;
      final name = file.fileName ?? file.path.split(RegExp(r'[\\/]')).last;
      form.files.add(MapEntry(
        entry.key.split('#').first,
        await MultipartFile.fromFile(file.path, filename: name, contentType: _mediaType(name)),
      ));
    }
    return _send(
      () => _dio.request<dynamic>(
        path,
        data: form,
        options: Options(method: method),
        onSendProgress: onSendProgress,
      ),
      parser,
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  Future<ApiResponse<T>> _send<T>(
    Future<Response<dynamic>> Function() call,
    JsonParser<T>? parser,
  ) async {
    try {
      final response = await call();
      final body = response.data;
      if (body is! Map) {
        throw const ApiException('Unexpected response from server', type: ApiErrorType.server);
      }
      if (body['success'] == false) {
        throw ApiException(
          body['message']?.toString() ?? 'Request failed',
          statusCode: response.statusCode,
          type: ApiErrorType.validation,
        );
      }
      final raw = body['data'];
      final data = parser != null ? parser(raw) : raw as T;
      return ApiResponse<T>(data: data, message: body['message']?.toString() ?? '');
    } catch (error, stack) {
      final exception = ApiException.from(error);
      if (kDebugMode && exception.type == ApiErrorType.server) {
        debugPrint('ApiProvider: $error\n$stack');
      }
      throw exception;
    }
  }

  /// Drops null / empty query values so they are not sent as "null".
  Map<String, dynamic>? _clean(Map<String, dynamic>? query) {
    if (query == null) return null;
    return Map.fromEntries(
      query.entries.where((e) => e.value != null && e.value.toString().isNotEmpty),
    );
  }

  /// The API accepts JPG, PNG and PDF; it checks the content type.
  DioMediaType _mediaType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'png':
        return DioMediaType('image', 'png');
      case 'pdf':
        return DioMediaType('application', 'pdf');
      default:
        return DioMediaType('image', 'jpeg');
    }
  }
}
