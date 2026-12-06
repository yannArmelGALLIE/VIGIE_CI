import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    required this.statusCode,
  });

  final String code;
  final String message;
  final int? statusCode;

  factory ApiException.fromDio(DioException exception) {
    final payload = exception.response?.data;
    final error = payload is Map ? payload['error'] : null;
    final code = error is Map ? error['code'] : null;
    final message = error is Map ? error['message'] : null;
    final statusCode = exception.response?.statusCode;

    return ApiException(
      code: code is String ? code : _fallbackCode(exception),
      message: message is String ? message : _fallbackMessage(exception),
      statusCode: statusCode,
    );
  }

  static String _fallbackCode(DioException exception) {
    if (exception.type == DioExceptionType.connectionTimeout ||
        exception.type == DioExceptionType.receiveTimeout ||
        exception.type == DioExceptionType.sendTimeout) {
      return 'TIMEOUT';
    }
    return exception.response == null ? 'NETWORK_ERROR' : 'HTTP_ERROR';
  }

  static String _fallbackMessage(DioException exception) {
    if (exception.type == DioExceptionType.connectionTimeout ||
        exception.type == DioExceptionType.receiveTimeout ||
        exception.type == DioExceptionType.sendTimeout) {
      return 'The request timed out.';
    }
    return exception.message ?? 'The request could not be completed.';
  }

  @override
  String toString() => 'ApiException($code, $statusCode): $message';
}
