import 'dart:convert';

import 'package:dio/dio.dart';

import '../constants/tencent_db_config.dart';
import '../network/network_error.dart';

/// 通过云函数 HTTP 触发器写入 PostgreSQL（纯 Dio POST，无 SDK 凭证）。
class TencentDbService {
  TencentDbService._();
  static final TencentDbService instance = TencentDbService._();

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: TencentDbConfig.connectTimeout,
      receiveTimeout: TencentDbConfig.receiveTimeout,
      headers: const {'Content-Type': 'application/json'},
    ),
  );

  Future<Map<String, dynamic>> insertMeasurement(Map<String, dynamic> payload) {
    return _invoke({...payload, 'action': 'insert'});
  }

  Future<List<Map<String, dynamic>>> listMeasurements(String therapistName) async {
    final result = await _invoke({
      'action': 'list',
      'therapist_name': therapistName,
    });
    return _rowsFromData(result['data']);
  }

  Future<Map<String, dynamic>> updateMeasurement(Map<String, dynamic> payload) {
    return _invoke({...payload, 'action': 'update'});
  }

  Future<void> deleteMeasurements(List<String> ids) async {
    await _invoke({'action': 'delete', 'ids': ids});
  }

  Future<List<String>> listCustomerNames(String therapistName) async {
    final result = await _invoke({
      'action': 'list_customer_names',
      'therapist_name': therapistName,
    });
    final data = result['data'];
    if (data is! List) return [];
    return data.map((e) => e.toString()).toList();
  }

  Future<Map<String, dynamic>> _invoke(Map<String, dynamic> body) async {
    try {
      final response = await _dio.post<dynamic>(
        TencentDbConfig.insertMeasurementUrl,
        data: body,
      );
      return _parseCloudFunctionResponse(response);
    } on DioException catch (e) {
      if (NetworkError.isRecoverable(e)) rethrow;
      throw Exception(_formatDioError(e));
    }
  }

  Map<String, dynamic> _parseCloudFunctionResponse(Response<dynamic> response) {
    final status = response.statusCode ?? 0;
    final body = _normalizePayload(response.data);

    if (body['success'] == false) {
      throw Exception(body['error']?.toString() ?? '云函数执行失败');
    }

    if (status >= 400) {
      final code = body['code']?.toString() ?? '';
      final msg = body['message'] ?? body['error'] ?? 'HTTP $status';
      if (code == 'INVALID_PATH') {
        throw Exception(
          '路径无效，请检查 tencent_db_config.dart 中的 '
          'path（当前：${TencentDbConfig.path}）',
        );
      }
      throw Exception('$code $msg'.trim());
    }

    return body;
  }

  Map<String, dynamic> _normalizePayload(dynamic raw) {
    dynamic current = raw;

    if (current is Map && current['body'] is String) {
      current = jsonDecode(current['body'] as String);
    } else if (current is String) {
      try {
        current = jsonDecode(current);
      } catch (_) {
        return {'success': false, 'error': current};
      }
    }

    if (current is Map<String, dynamic>) return current;
    if (current is Map) return Map<String, dynamic>.from(current);

    return {'success': false, 'error': '云函数返回无法解析：$raw'};
  }

  String _formatDioError(DioException e) {
    final data = e.response?.data;
    if (data != null) {
      try {
        final body = _normalizePayload(data);
        if (body['error'] != null) {
          return body['error'].toString();
        }
        if (body['message'] != null) {
          return body['message'].toString();
        }
        if (body['code'] != null) {
          return '${body['code']} ${body['message'] ?? ''}'.trim();
        }
      } catch (_) {}
    }
    return e.message ?? 'HTTP 请求失败';
  }

  List<Map<String, dynamic>> _rowsFromData(dynamic data) {
    if (data is List) {
      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    if (data is Map) {
      return [Map<String, dynamic>.from(data)];
    }
    return [];
  }
}
