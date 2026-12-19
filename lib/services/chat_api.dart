import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'api_session_client.dart';

class SocialApiException implements Exception {
  const SocialApiException(
    this.message, {
    this.statusCode = 0,
    this.authRequired = false,
    this.banned = false,
    this.banReason = '',
    this.communityDisabled = false,
  });

  final String message;
  final int statusCode;
  final bool authRequired;
  final bool banned;
  final String banReason;
  final bool communityDisabled;

  @override
  String toString() => message;
}

class ChatApi {
  ChatApi(this.client);

  static const _socialUrl = 'https://pontpontbagshop.com/api/social.php';
  static const _shopUrl = 'https://pontpontbagshop.com/api/shop.php';
  final ApiSessionClient client;

  Future<JsonMap> social(String action, [JsonMap payload = const {}]) async {
    final response = await client.post(
      Uri.parse(_socialUrl),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'action': action, ...payload}),
    );
    return _decodeSocial(response);
  }

  /// Sends a Live Chat query to `api/shop.php` (`CHAT_MESSAGE`), matching web storefront.js
  Future<JsonMap> sendLiveChatMessage({
    required String message,
    required String sessionId,
    List<JsonMap> history = const [],
  }) async {
    final response = await client.post(
      Uri.parse(_shopUrl),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'action': 'CHAT_MESSAGE',
        'sessionId': sessionId,
        'message': message,
        'history': history,
      }),
    );
    final decoded = _tryDecodeMap(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        jsonString(
          decoded['error'] ?? decoded['message'],
          'Live Chat error (${response.statusCode})',
        ),
      );
    }
    return decoded;
  }

  JsonMap _tryDecodeMap(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return jsonMap(decoded);
    } catch (_) {}
    return <String, dynamic>{};
  }

  JsonMap _decodeSocial(http.Response response) {
    final json = _tryDecodeMap(response.body);
    if (json.isEmpty) {
      throw SocialApiException(
        'Unexpected server response (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
    final isError =
        response.statusCode < 200 ||
        response.statusCode >= 300 ||
        json['ok'] == false ||
        json['success'] == false;
    if (isError) {
      throw SocialApiException(
        jsonString(json['error'] ?? json['message'], 'Request failed'),
        statusCode: response.statusCode,
        authRequired:
            response.statusCode == 401 || jsonBool(json['authRequired']),
        banned: jsonBool(json['banned']),
        banReason: jsonString(json['banReason']),
        communityDisabled: jsonBool(json['communityDisabled']),
      );
    }
    return json;
  }
}
