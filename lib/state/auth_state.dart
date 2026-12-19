import 'package:flutter/foundation.dart';

import '../models.dart';
import '../services/account_api.dart';
import '../services/api_session_client.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.city,
    required this.address,
    required this.role,
    this.avatar = '',
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final String city;
  final String address;
  final String role;
  final String avatar;

  factory AuthUser.fromJson(JsonMap json) => AuthUser(
    id: jsonString(json['id'] ?? json['userId']),
    name: jsonString(json['name']),
    email: jsonString(json['email']),
    phone: jsonString(json['phone']),
    city: jsonString(json['city']),
    address: jsonString(json['address']),
    role: jsonString(json['role'], 'customer'),
    avatar: jsonString(json['avatar']),
  );
}

class AuthState extends ChangeNotifier {
  AuthState(this.api, this.sessionClient);

  final AccountApi api;
  final ApiSessionClient sessionClient;
  AuthUser? user;
  bool isLoading = false;
  String? error;
  JsonMap bootstrapData = {};

  bool get isAuthenticated => user != null;
  bool get isCustomer => user?.role == 'customer';
  List<JsonMap> get orders {
    final scoped = jsonMap(bootstrapData['db']);
    return jsonMapList(
      bootstrapData['orders'] ?? scoped['orders'],
    );
  }

  Future<void> initialize() async {
    await sessionClient.restoreSession();
    isLoading = true;
    notifyListeners();
    try {
      final data = await api.bootstrap();
      bootstrapData = data;
      final current = jsonMap(data['currentUser']);
      if (current.isNotEmpty) user = AuthUser.fromJson(current);
    } catch (_) {
      // Public storefront bootstrap is expected to work without a session.
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) => _authenticate(
    () => api.login(email, password),
  );

  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? city,
    String? address,
  }) => _authenticate(() => api.register(name: name, email: email, phone: phone, password: password, city: city, address: address));

  Future<bool> _authenticate(Future<JsonMap> Function() request) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final data = await request();
      bootstrapData = data;
      final token = jsonString(data['token'] ?? data['accessToken']);
      if (token.isNotEmpty) await sessionClient.setBearerToken(token);
      final current = jsonMap(data['currentUser'] ?? data['user']);
      if (current.isNotEmpty) {
        user = AuthUser.fromJson(current);
      } else {
        final bootstrap = await api.bootstrap();
        bootstrapData = bootstrap;
        final bootstrapUser = jsonMap(bootstrap['currentUser']);
        if (bootstrapUser.isNotEmpty) user = AuthUser.fromJson(bootstrapUser);
      }
      return isAuthenticated;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await api.logout();
    } catch (_) {}
    await sessionClient.clearSession();
    user = null;
    notifyListeners();
  }

  Future<bool> updateProfile({required String name, required String phone, required String city, required String address}) async {
    if (user == null) return false;
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final data = await api.updateProfile(
        userId: user!.id,
        name: name,
        phone: phone,
        city: city,
        address: address,
      );
      final updated = jsonMap(data['user'] ?? data['currentUser']);
      if (updated.isNotEmpty) {
        user = AuthUser.fromJson(updated);
      } else if (user != null) {
        user = AuthUser(
          id: user!.id,
          name: name,
          email: user!.email,
          phone: phone,
          city: city,
          address: address,
          role: user!.role,
          avatar: user!.avatar,
        );
      }
      return true;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> uploadAvatar(String imagePath) async {
    if (user == null) return false;
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final data = await api.uploadAvatar(
        userId: user!.id,
        imagePath: imagePath,
      );
      final updated = jsonMap(data['user'] ?? data['currentUser']);
      if (updated.isNotEmpty) {
        user = AuthUser.fromJson(updated);
      } else {
        final url = jsonString(data['url']);
        if (url.isNotEmpty && user != null) {
          user = AuthUser(
            id: user!.id,
            name: user!.name,
            email: user!.email,
            phone: user!.phone,
            city: user!.city,
            address: user!.address,
            role: user!.role,
            avatar: url,
          );
        }
      }
      return true;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> removeAvatar() async {
    if (user == null) return false;
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final data = await api.removeAvatar(userId: user!.id);
      final updated = jsonMap(data['user'] ?? data['currentUser']);
      if (updated.isNotEmpty) {
        user = AuthUser.fromJson(updated);
      } else if (user != null) {
        user = AuthUser(
          id: user!.id,
          name: user!.name,
          email: user!.email,
          phone: user!.phone,
          city: user!.city,
          address: user!.address,
          role: user!.role,
          avatar: '',
        );
      }
      return true;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
