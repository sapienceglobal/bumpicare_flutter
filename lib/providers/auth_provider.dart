import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  String? _token;
  String? _name;
  Map<String, dynamic>? _userData;

  final Dio _dio = ApiService().dio;

  bool get isLoggedIn => _token != null;
  String? get name => _name;
  Map<String, dynamic>? get user => _userData;

  // ✅ Selected Address getter
  Map<String, dynamic>? get selectedAddress {
    if (_userData == null || _userData!['address'] == null) return null;
    final addresses = _userData!['address'] as List;
    return addresses.firstWhere(
      (addr) => addr['selected'] == true,
      orElse: () => addresses.isNotEmpty ? addresses[0] : null,
    );
  }

  // ✅ Login (save token & name)
  Future<void> login(String token, String name) async {
    _token = token;
    _name = name;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('name', name);

    // ✅ Add token in Dio headers
    _dio.options.headers['Authorization'] = 'Bearer $token';

    await fetchUserData();
    notifyListeners();
  }

  // ✅ Auto Login
  Future<void> loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    _name = prefs.getString('name');

    if (_token != null) {
      _dio.options.headers['Authorization'] = 'Bearer $_token';
      await fetchUserData();
    }
    notifyListeners();
  }

  // ✅ Fetch User Data (from API using Dio)
  Future<void> fetchUserData() async {
    try {
      // final response = await _dio.get("http://192.168.1.5:3000/api/users/me");
      final response = await _dio.get("https://bumpicare-backend.vercel.app/api/users/me");
      // print("🟢 response userdata: ${response.data}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        final newData = response.data['data'];
        if (_userData != newData) {
          _userData = newData;
        }
      } else {
        _userData = null;
      }
      notifyListeners();
    } catch (e) {
      print("❌ Error fetching user data: $e");
    }
  }
  
  void updateUserAddress(List<dynamic> updatedAddresses) {
  if (_userData != null) {
    _userData!['address'] = updatedAddresses;
    notifyListeners();
  }
}

void deleteUserAddress(List<dynamic> updatedAddresses) {
  if (_userData != null) {
    _userData!['address'] = updatedAddresses;
    notifyListeners();
  }
}

  // ✅ Logout
  Future<void> logout() async {
    _token = null;
    _name = null;
    _userData = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.remove('auth_token');
    await prefs.remove('name');

    _dio.options.headers.remove('Authorization');
    notifyListeners();
  }
}
