import 'dart:developer' as dev;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:obd_vision/core/config/app_env.dart';
import 'package:obd_vision/core/errors/exceptions.dart';

/// HTTP client wrapper around [Dio] for communicating with the OBD AI Engine.
class AiEngineClient {
  final Dio _dio;
  final String? Function()? _authTokenProvider;

  AiEngineClient({
    Dio? dio,
    String? Function()? authTokenProvider,
  })  : _authTokenProvider = authTokenProvider,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppEnv.aiEngineBaseUrl,
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 20),
                sendTimeout: const Duration(seconds: 10),
                headers: const {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            ) {
    if (kDebugMode && dio == null) {
      _dio.interceptors.add(
        LogInterceptor(
          requestBody: false,
          responseBody: false,
          logPrint: (obj) => dev.log(obj.toString(), name: 'AiEngineClient'),
        ),
      );
    }
  }

  Options? _authOptions() {
    final token = _authTokenProvider?.call();
    if (token == null || token.trim().isEmpty) return null;
    return Options(headers: {'Authorization': 'Bearer ${token.trim()}'});
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final data = await getAny(path, queryParameters: queryParameters);
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw const ServerException('Unexpected JSON object format from AI Engine');
  }

  Future<dynamic> getAny(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        options: _authOptions(),
      );
      return response.data;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw const NetworkTimeoutException('AI Engine request timed out');
      }
      throw ServerException(
        e.message ?? 'AI Engine communication failure',
        statusCode: e.response?.statusCode,
      );
    }
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> data,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: data,
        options: _authOptions(),
      );
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      if (response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
      throw const ServerException('Unexpected response format from AI Engine');
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw const NetworkTimeoutException('AI Engine request timed out');
      }
      throw ServerException(
        e.message ?? 'AI Engine communication failure',
        statusCode: e.response?.statusCode,
      );
    }
  }
}
