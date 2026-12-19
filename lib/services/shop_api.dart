import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models.dart';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ShopApi {
  ShopApi({http.Client? client}) : _client = client ?? http.Client();

  static const baseUrl = 'https://pontpontbagshop.com/api/shop.php';
  static final _endpoint = Uri.parse(baseUrl);

  final http.Client _client;

  Uri get imageBaseUri => Uri.parse('https://pontpontbagshop.com/');

  Future<ShopBootstrap> fetchBootstrap() async {
    final uri = _endpoint.replace(queryParameters: {'action': 'BOOTSTRAP'});
    final json = await _send(() => _client.get(uri));
    return ShopBootstrap.fromJson(json);
  }

  Future<CouponValidation> validateCoupon({
    required String code,
    required double subtotal,
  }) async {
    final json = await _post('VALIDATE_COUPON', {
      'code': code,
      'subtotal': subtotal,
    });
    final result = CouponValidation.fromJson(json);
    if (!result.valid) {
      throw ApiException(
        result.message.isNotEmpty ? result.message : 'Coupon is not valid.',
      );
    }
    return result;
  }

  Future<String> uploadSlip(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw const ApiException('Could not read the selected payment slip.');
    }
    final bytes = await file.readAsBytes();
    final extension = path.toLowerCase().split('.').last;
    final mimeType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
    final slipData =
        'data:$mimeType;base64,${base64Encode(bytes)}';
    final json = await _send(
      () => _client.post(
        _endpoint,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'action': 'UPLOAD_SLIP',
          'slip_data': slipData,
        }),
      ),
    );
    final url = jsonString(
      json['slipUrl'] ?? json['url'] ?? json['imageUrl'] ?? json['path'],
    );
    if (json['ok'] == false || json['success'] == false || url.isEmpty) {
      throw ApiException(_errorMessage(json, 200));
    }
    return url;
  }

  Future<OrderResult> createOrder({
    required List<JsonMap> items,
    required String customerName,
    required String phone,
    String city = '',
    required String address,
    required String paymentMethod,
    String? paymentSlip,
    String? couponCode,
    String? notes,
  }) async {
    final order = <String, dynamic>{
      'items': items,
      'customerName': customerName,
      'phone': phone,
      if (city.isNotEmpty) 'city': city,
      'address': address,
      'paymentMethod': paymentMethod,
      if (paymentSlip != null && paymentSlip.isNotEmpty) 'paymentSlip': paymentSlip,
      if (couponCode != null && couponCode.isNotEmpty) 'couponCode': couponCode,
      if (notes != null && notes.isNotEmpty) 'note': notes,
    };
    final json = await _send(
      () => _client.post(
        _endpoint,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'action': 'CREATE_ORDER', 'order': order}),
      ),
    );
    if (json['ok'] == false || json['success'] == false) {
      throw ApiException(_errorMessage(json, 200));
    }
    final createdOrder = jsonMap(json['order']);
    return OrderResult.fromJson(createdOrder.isNotEmpty ? createdOrder : json);
  }

  Future<JsonMap> _post(String action, JsonMap payload) => _send(
    () => _client.post(
      _endpoint,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
      },
      body: jsonEncode({'action': action, ...payload}),
    ),
  );

  Future<JsonMap> _send(Future<http.Response> Function() send) async {
    try {
      final response = await send().timeout(const Duration(seconds: 25));
      final json = _decode(response.body, response.statusCode);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(_errorMessage(json, response.statusCode));
      }
      if (json['success'] == false) {
        throw ApiException(_errorMessage(json, response.statusCode));
      }
      return json;
    } on ApiException {
      rethrow;
    } on http.ClientException {
      throw const ApiException(
        'Could not reach the shop. Check your internet connection and try again.',
      );
    } on SocketException {
      throw const ApiException(
        'Could not reach the shop. Check your internet connection and try again.',
      );
    } on TimeoutException {
      throw const ApiException('The shop server took too long to respond.');
    }
  }

  JsonMap _decode(String body, int statusCode) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return jsonMap(decoded);
    } on FormatException {
      throw ApiException(
        statusCode == 406
            ? 'The shop server rejected this request (HTTP 406). Please contact the shop administrator.'
            : 'The shop server returned an unreadable response (HTTP $statusCode).',
      );
    }
    throw ApiException(
      'The shop server returned an unexpected response (HTTP $statusCode).',
    );
  }

  String _errorMessage(JsonMap json, int statusCode) {
    final message = jsonString(
      json['message'] ?? json['error'] ?? json['detail'],
    );
    if (message.isNotEmpty) return message;
    if (statusCode == 406) {
      return 'The shop server rejected this request (HTTP 406). Please contact the shop administrator.';
    }
    return 'The request failed (HTTP $statusCode). Please try again.';
  }

  void close() => _client.close();
}
