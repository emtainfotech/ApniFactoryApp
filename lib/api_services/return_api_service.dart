import 'dart:convert';
import 'package:image_picker/image_picker.dart';

import 'package:apni_factory/api_services/api_client.dart';
import 'package:apni_factory/api_services/api_end_point.dart';
import 'package:apni_factory/model/return_request_model.dart';
import 'package:dio/dio.dart';

class ReturnApiService {
  static final Dio _dio = ApiClient.instance.dio;

  static Future<List<ReturnPolicyReason>> fetchPolicies() async {
    try {
      final resp = await _dio.get(ApiEndPoint.returnPoliciesApi);
      final body = resp.data;
      if (body is Map && body['status'] == true && body['data'] is Map) {
        final raw = (body['data']['reasons'] as List?) ?? const [];
        return raw
            .whereType<Map>()
            .map((m) =>
                ReturnPolicyReason.fromJson(Map<String, dynamic>.from(m)))
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  static Future<ReturnOrderEligibility?> fetchOrderEligibility({
    required String orderno,
    int? orderId,
    int? customerId,
  }) async {
    try {
      final resp = await _dio.post(
        ApiEndPoint.returnEligibilityApi,
        data: {
          if (orderId != null && orderId > 0) 'order_id': orderId,
          'orderno': orderno,
          if (customerId != null && customerId > 0) 'customer_id': customerId,
        },
      );
      final body = resp.data;
      if (body is Map && body['status'] == true && body['data'] is Map) {
        return ReturnOrderEligibility.fromJson(
          Map<String, dynamic>.from(body['data'] as Map),
        );
      }
    } catch (_) {}
    return null;
  }

  static Future<List<ReturnRequestModel>> fetchBuyerReturns({
    required int customerId,
    String? orderno,
  }) async {
    try {
      final resp = await _dio.get(
        ApiEndPoint.returnsApi,
        queryParameters: {
          'customer_id': customerId,
          if (orderno != null && orderno.trim().isNotEmpty) 'orderno': orderno,
        },
      );
      final body = resp.data;
      if (body is Map && body['status'] == true && body['data'] is List) {
        return (body['data'] as List)
            .whereType<Map>()
            .map((m) =>
                ReturnRequestModel.fromJson(Map<String, dynamic>.from(m)))
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  static Future<ReturnRequestModel?> fetchReturnDetail({
    required String rmaOrId,
    required int customerId,
  }) async {
    try {
      final resp = await _dio.get(
        '${ApiEndPoint.returnsApi}/$rmaOrId',
        queryParameters: {'customer_id': customerId},
      );
      final body = resp.data;
      if (body is Map && body['status'] == true && body['data'] is Map) {
        return ReturnRequestModel.fromJson(
          Map<String, dynamic>.from(body['data'] as Map),
        );
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>> submitReturnRequest({
    required int customerId,
    int? orderId,
    required String orderno,
    required String reasonCode,
    required String returnType,
    required List<Map<String, dynamic>> items,
    String? remarks,
    String? batchNumber,
    String? mfgDate,
    String? shadeCode,
    List<XFile> evidenceFiles = const [],
    required String idempotencyKey,
  }) async {
    try {
      final formMap = <String, dynamic>{
        'customer_id': customerId,
        if (orderId != null && orderId > 0) 'order_id': orderId,
        'orderno': orderno,
        'reason_code': reasonCode,
        'return_type': returnType,
        'items': jsonEncode(items),
        'idempotency_key': idempotencyKey,
        if (remarks != null && remarks.trim().isNotEmpty)
          'remarks': remarks.trim(),
        if (batchNumber != null && batchNumber.trim().isNotEmpty)
          'batch_number': batchNumber.trim(),
        if (mfgDate != null && mfgDate.trim().isNotEmpty)
          'mfg_date': mfgDate.trim(),
        if (shadeCode != null && shadeCode.trim().isNotEmpty)
          'shade_code': shadeCode.trim(),
      };

      final List<MultipartFile> uploads = [];
      for (final file in evidenceFiles) {
        final bytes = await file.readAsBytes();
        final fname = file.name.isNotEmpty
            ? file.name
            : file.path.split('/').last.split('\\').last;
        uploads.add(MultipartFile.fromBytes(
          bytes,
          filename: fname.isNotEmpty ? fname : 'evidence.jpg',
        ));
      }
      if (uploads.isNotEmpty) {
        formMap['evidence'] = uploads;
      }

      final resp = await _dio.post(
        ApiEndPoint.returnsApi,
        data: FormData.fromMap(formMap),
        options: Options(contentType: 'multipart/form-data'),
      );

      final body = resp.data;
      if (body is Map && body['status'] == true) {
        return {
          'ok': true,
          'message': (body['msg'] ?? 'Return request submitted.').toString(),
          'data': body['data'] is Map
              ? ReturnRequestModel.fromJson(
                  Map<String, dynamic>.from(body['data'] as Map))
              : null,
        };
      }

      return {
        'ok': false,
        'message': (body is Map ? body['msg'] : null)?.toString() ??
            'Unable to submit return request.',
      };
    } on DioException catch (e) {
      final data = e.response?.data;
      String msg = 'Unable to submit return request.';
      if (data is Map) {
        if (data['errors'] is Map && (data['errors'] as Map).isNotEmpty) {
          final firstErr = (data['errors'] as Map).values.first;
          if (firstErr is List && firstErr.isNotEmpty) {
            msg = firstErr.first.toString();
          } else {
            msg = firstErr.toString();
          }
        } else if (data['msg'] != null) {
          msg = data['msg'].toString();
        } else if (data['message'] != null) {
          msg = data['message'].toString();
        }
      }
      return {'ok': false, 'message': msg};
    } catch (_) {
      return {
        'ok': false,
        'message': 'An unexpected error occurred while submitting the return.',
      };
    }
  }
}
