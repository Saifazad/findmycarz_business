import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_config.dart';
import 'api_exceptions.dart';

class DioClient {
  late final Dio _dio;

  // Singleton instance
  static final DioClient _instance = DioClient._internal();
  static String? _impersonatedToken;

  static void setImpersonatedToken(String? token) {
    final trimmed = token?.trim();
    _impersonatedToken =
        (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
  }

  factory DioClient() => _instance;

  DioClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(milliseconds: ApiConfig.connectTimeout),
        receiveTimeout: const Duration(milliseconds: ApiConfig.receiveTimeout),
        responseType: ResponseType.json,
        contentType: Headers.jsonContentType,
        headers: {
          'Accept': 'application/json',
        },
      ),
    );

    // Dynamic Auth Token Interceptor (Bearer Token - Laravel Sanctum)
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.data is FormData) {
            final formData = options.data as FormData;
            options.headers.remove('Content-Type');
            options.headers.remove('content-type');
            options.contentType =
                'multipart/form-data; boundary=${formData.boundary}';
          }
          if (_impersonatedToken != null && _impersonatedToken!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_impersonatedToken';
          } else {
            try {
              final prefs = await SharedPreferences.getInstance();
              final token = prefs.getString('business_auth_token');
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
            } catch (_) {}
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) async {
          if (e.response?.statusCode == 401 && _impersonatedToken == null) {
            try {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('business_auth_token');
            } catch (_) {}
          }
          return handler.next(e);
        },
      ),
    );

    // Table-style clean logging in debug mode
    if (kDebugMode) {
      _dio.interceptors.add(
        PrettyDioLogger(
          requestHeader: false,
          requestBody: true,
          responseBody: true,
          responseHeader: false,
          error: true,
          compact: true,
          maxWidth: 90,
          enabled: kDebugMode,
          logPrint: (object) => debugPrint(object.toString()),
        ),
      );
    }
  }

  // GET Request
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      return response;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  static dynamic _sanitizeForJson(dynamic data) {
    if (data is Map) {
      return data.map(
          (key, value) => MapEntry(key.toString(), _sanitizeForJson(value)));
    } else if (data is List) {
      return data.map(_sanitizeForJson).toList();
    }
    return data;
  }

  // POST Request
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final sanitizedData = _sanitizeForJson(data);
      final response = await _dio.post(
        path,
        data: sanitizedData,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      return response;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // PUT Request
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final sanitizedData = _sanitizeForJson(data);
      final response = await _dio.put(
        path,
        data: sanitizedData,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      return response;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // DELETE Request
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      return response;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
