import "dart:async";

import "package:dio/dio.dart";

import "api_config.dart";
import "api_failure.dart";
import "api_failure_mapper.dart";

class ApiClient {
  ApiClient({Dio? dio}) : _dio = dio ?? _createDio();

  final Dio _dio;
  final _reachability = StreamController<bool>.broadcast();

  /// true = serwer odpowiedział, false = brak połączenia, timeout albo
  /// bramka/API niedostępne (502, 503, 504)
  Stream<bool> get serverReachability => _reachability.stream;

  void dispose() => _reachability.close();

  static Dio _createDio() => Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {if (ApiConfig.devAccessToken.isNotEmpty) "Authorization": "Bearer ${ApiConfig.devAccessToken}"},
    ),
  );

  void _report(bool reachable) {
    if (!_reachability.isClosed) {
      _reachability.add(reachable);
    }
  }

  Future<T> _send<T>(Future<Response<T>> Function() request) async {
    try {
      final response = await request();
      _report(true);
      return response.data as T;
    } on DioException catch (e) {
      final failure = mapDioException(e);
      final status = e.response?.statusCode;

      if (failure is OfflineFailure || failure is TimeoutFailure || status == 502 || status == 503 || status == 504) {
        _report(false);
      } else if (e.response != null) {
        _report(true);
      }
      throw failure;
    }
  }

  Future<T> get<T>(String path, {Map<String, dynamic>? queryParameters}) {
    return _send<T>(() => _dio.get<T>(path, queryParameters: queryParameters));
  }

  Future<T> post<T>(String path, {Object? data, Map<String, dynamic>? queryParameters}) {
    return _send<T>(() => _dio.post<T>(path, data: data, queryParameters: queryParameters));
  }

  Future<T> upload<T>(String path, FormData data) {
    return _send<T>(
      () => _dio.post<T>(
        path,
        data: data,
        options: Options(sendTimeout: const Duration(seconds: 120), receiveTimeout: const Duration(seconds: 120)),
      ),
    );
  }
}
