import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'api_session_client.dart';

class ChatApi {
  ChatApi(this.client);

  static const _socialUrl = 'https://pontpontbagshop.com/api/social.php';
  final ApiSessionClient client;

  Future<JsonMap> social(String action, [JsonMap payload = const {}]) async {
    final response = await client.post(
      Uri.parse(_socialUrl),
      headers: const {'Accept': 'application/json', 'Content-Type': 'application/json'},
      body: jsonEncode({'action': action, ...payload}),
    );
    return _decode(response);
  }

  JsonMap _decode(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) throw Exception('Unexpected server response');
    final json = jsonMap(decoded);
    if (response.statusCode < 200 || response.statusCode >= 300 || json['success'] == false) {
      throw Exception(jsonString(json['message'] ?? json['error'] ?? 'Request failed'));
    }
    return json;
  }
}
