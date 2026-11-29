import "package:dio/dio.dart";
import "api_failure.dart";

String? extractServerMessage(Object? data) {
  if (data is Map<String, dynamic>) {
    final message = data["detail"] ?? data["error"];
    if (message is String && message.isNotEmpty) {
      return message;
    }
  }
  return null;
}

ApiFailure mapDioException(DioException e) {
  final message = extractServerMessage(e.response?.data);

  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return TimeoutFailure(serverMessage: message);
    case DioExceptionType.connectionError:
      return OfflineFailure(serverMessage: message);
    case DioExceptionType.badResponse:
      return _fromStatus(e.response?.statusCode, message);
    case DioExceptionType.badCertificate:
    case DioExceptionType.cancel:
    case DioExceptionType.unknown:
      return ServerUnavailableFailure(serverMessage: message);
  }
}

ApiFailure _fromStatus(int? status, String? message) {
  return switch (status) {
    400 => ValidationFailure(serverMessage: message),
    401 => UnauthorizedFailure(serverMessage: message),
    403 => ForbiddenFailure(serverMessage: message),
    404 => NotFoundFailure(serverMessage: message),
    409 => ConflictFailure(serverMessage: message),
    429 => ThrottledFailure(serverMessage: message),
    503 => MaintenanceFailure(serverMessage: message),
    _ => ServerUnavailableFailure(serverMessage: message),
  };
}
