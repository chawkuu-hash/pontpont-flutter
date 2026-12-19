import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'api_session_client.dart';

class AccountApi {
  AccountApi(this.client);

  static const baseUrl = 'https://pontpontbagshop.com/api/shop.php';
  final ApiSessionClient client;

  Future<JsonMap> login(String email, String password) =>
      _post('LOGIN', {'email': email, 'password': password});

  Future<JsonMap> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? city,
    String? address,
  }) => _post('REGISTER', {
    'name': name,
    'email': email,
    'phone': phone,
    'password': password,
    if (city != null && city.isNotEmpty) 'city': city,
    if (address != null && address.isNotEmpty) 'address': address,
  });

  Future<JsonMap> logout() => _post('LOGOUT', {});

  Future<JsonMap> bootstrap() async =>
      _get(Uri.parse('$baseUrl?action=BOOTSTRAP'));

  Future<JsonMap> updateProfile({
    required String userId,
    required String name,
    required String phone,
    String? city,
    required String address,
  }) => _post('UPDATE_PROFILE', {
    'userId': userId,
    'name': name,
    'phone': phone,
    if (city != null && city.isNotEmpty) 'city': city,
    'address': address,
  });

  Future<JsonMap> checkVersion() => _post('CHECK_VERSION', {});

  Future<JsonMap> uploadAvatar({
    required String userId,
    required String imagePath,
  }) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      throw Exception('Selected photo could not be read.');
    }
    final bytes = await file.readAsBytes();
    final ext = imagePath.toLowerCase().split('.').last;
    final mime = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
    final dataUri = 'data:$mime;base64,${base64Encode(bytes)}';
    return _post('UPLOAD_AVATAR', {
      'userId': userId,
      'avatar_data': dataUri,
    });
  }

  Future<JsonMap> removeAvatar({required String userId}) =>
      _post('REMOVE_AVATAR', {'userId': userId});

  Future<JsonMap> _post(String action, JsonMap payload) async {
    final uri = Uri.parse(baseUrl);
    final response = await client.post(
      uri,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'action': action, ...payload}),
    );
    return _decode(response);
  }

  Future<JsonMap> _get(Uri uri) async {
    final response = await client.get(uri, headers: const {'Accept': 'application/json'});
    return _decode(response);
  }

  JsonMap _decode(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) throw Exception('Unexpected server response');
    final json = jsonMap(decoded);
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        json['ok'] == false ||
        json['success'] == false) {
      throw Exception(jsonString(json['message'] ?? json['error'] ?? 'Request failed'));
    }
    return json;
  }
}
