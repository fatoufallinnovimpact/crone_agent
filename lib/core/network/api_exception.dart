import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

/// Erreur API normalisée.
/// [message] = message serveur s'il existe, sinon [messageKey] = clé de
/// traduction (résolue dans la couche présentation).
class ApiException extends Equatable implements Exception {
  const ApiException({this.message, this.messageKey, this.statusCode, this.code});

  final String? message;
  final String? messageKey;
  final int? statusCode;
  final String? code;

  static const String _biometricErrorCode = 'CRN-AUTH-009';

  bool get isBiometricNotEnabled => code == _biometricErrorCode;
  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403 || statusCode == 404;

  factory ApiException.fromDio(DioException e) {
    final status = e.response?.statusCode;
    final body = e.response?.data;

    String? serverMessage;
    String? errorCode;
    if (body is Map) {
      errorCode = body['errorCode']?.toString();
      final msg = body['message'];
      final err = body['error'];
      if (msg is String && msg.isNotEmpty) {
        serverMessage = msg;
      } else if (err is Map) {
        serverMessage = err['message']?.toString();
      } else if (err is String && err.isNotEmpty) {
        serverMessage = err;
      }
      final fieldErrors = body['errors'] ?? body['fieldErrors'];
      if (fieldErrors is Map && fieldErrors.isNotEmpty) {
        final detail = fieldErrors.values.map((v) => v.toString()).join(' • ');
        serverMessage = serverMessage != null
            ? '$serverMessage ($detail)'
            : detail;
      } else if (fieldErrors is List && fieldErrors.isNotEmpty) {
        final detail = fieldErrors.map((v) => v.toString()).join(' • ');
        serverMessage = serverMessage != null
            ? '$serverMessage ($detail)'
            : detail;
      }
    }

    if (errorCode == _biometricErrorCode) {
      return ApiException(
        messageKey: 'errors.biometric_not_enabled',
        statusCode: status,
        code: errorCode,
      );
    }
    if (serverMessage != null && serverMessage.isNotEmpty) {
      return ApiException(
        message: serverMessage,
        statusCode: status,
        code: errorCode,
      );
    }

    String key;
    switch (status) {
      case 400:
        key = 'errors.bad_request';
      case 401:
        key = 'errors.invalid_credentials';
      case 403:
        key = 'errors.forbidden';
      case 404:
        key = 'errors.not_found';
      case 500:
      case 502:
      case 503:
        key = 'errors.server';
      default:
        if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout) {
          key = 'errors.timeout';
        } else if (e.type == DioExceptionType.connectionError) {
          key = 'errors.no_connection';
        } else {
          key = 'errors.unknown';
        }
    }
    return ApiException(messageKey: key, statusCode: status, code: errorCode);
  }

  const ApiException.key(String key) : this(messageKey: key);

  @override
  List<Object?> get props => [message, messageKey, statusCode, code];
}
