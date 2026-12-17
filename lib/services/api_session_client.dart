import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiSessionClient extends http.BaseClient {
  ApiSessionClient({http.Client? inner}) : _inner = inner ?? http.Client();

  final http.Client _inner;
  String? bearerToken;
  String? sessionCookie;

  static const _tokenKey = 'pontpont_bearer_token';
  static const _cookieKey = 'pontpont_session_cookie';

  Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    bearerToken = prefs.getString(_tokenKey);
    sessionCookie = prefs.getString(_cookieKey);
  }

  Future<void> setBearerToken(String? token) async {
    bearerToken = token?.trim().isEmpty == true ? null : token;
    final prefs = await SharedPreferences.getInstance();
    if (bearerToken == null) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, bearerToken!);
    }
  }

  Future<void> clearSession() async {
    bearerToken = null;
    sessionCookie = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_cookieKey);
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (bearerToken != null && bearerToken!.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $bearerToken';
    }
    if (sessionCookie != null && sessionCookie!.isNotEmpty) {
      request.headers['Cookie'] = sessionCookie!;
    }
    final response = await _inner.send(request);
    final setCookie = response.headers['set-cookie'];
    if (setCookie != null) {
      final match = RegExp(r'pontpont_session=[^;]+').firstMatch(setCookie);
      if (match != null) {
        sessionCookie = match.group(0);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cookieKey, sessionCookie!);
      }
    }
    return response;
  }

  @override
  void close() => _inner.close();
}
