import 'package:dio/dio.dart';

enum ApiErrorType {
  noInternet,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  validation,
  server,
  cancelled,
  unknown,
}

/// The only error type repositories and controllers deal with.
/// [message] is always safe to show to the user.
class ApiException implements Exception {
  final String message;
  final ApiErrorType type;
  final int? statusCode;
  final List<String> details;

  const ApiException(
    this.message, {
    this.type = ApiErrorType.unknown,
    this.statusCode,
    this.details = const [],
  });

  bool get isUnauthorized => type == ApiErrorType.unauthorized;
  bool get isNetwork => type == ApiErrorType.noInternet || type == ApiErrorType.timeout;

  /// Any error → ApiException with a friendly message.
  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) return ApiException._fromDio(error);
    if (error is FormatException || error is TypeError) {
      return const ApiException(
        'We received unexpected data from the server. Please try again.',
        type: ApiErrorType.server,
      );
    }
    return const ApiException('Something went wrong. Please try again.');
  }

  factory ApiException._fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          'The server is taking too long. Please check your internet and try again.',
          type: ApiErrorType.timeout,
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          'No internet connection. Please check your network.',
          type: ApiErrorType.noInternet,
        );
      case DioExceptionType.cancel:
        return const ApiException('Request cancelled', type: ApiErrorType.cancelled);
      case DioExceptionType.badCertificate:
        return const ApiException('Secure connection failed.', type: ApiErrorType.server);
      // default (not a full list): newer dio versions add more types.
      default:
        break;
    }

    final status = e.response?.statusCode;
    final body = e.response?.data;
    String? serverMessage;
    var details = const <String>[];
    if (body is Map) {
      serverMessage = body['message']?.toString();
      final raw = body['details'];
      if (raw is List) details = raw.map((d) => d.toString()).toList();
    }

    if (status == null) {
      return const ApiException(
        'Could not reach SipUp. Please check your internet.',
        type: ApiErrorType.noInternet,
      );
    }
    final type = switch (status) {
      400 || 422 => ApiErrorType.validation,
      401 => ApiErrorType.unauthorized,
      403 => ApiErrorType.forbidden,
      404 => ApiErrorType.notFound,
      409 => ApiErrorType.conflict,
      >= 500 => ApiErrorType.server,
      _ => ApiErrorType.unknown,
    };
    final fallback = switch (type) {
      ApiErrorType.unauthorized => 'Session expired. Please login again.',
      ApiErrorType.server => 'Server error. Please try again in a moment.',
      _ => 'Something went wrong. Please try again.',
    };
    return ApiException(
      // Never show raw 5xx internals to the user.
      type == ApiErrorType.server ? fallback : (serverMessage ?? fallback),
      type: type,
      statusCode: status,
      details: details,
    );
  }

  @override
  String toString() => 'ApiException($statusCode, $type): $message';
}
