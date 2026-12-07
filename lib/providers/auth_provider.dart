import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/event_service.dart';

/// Holds the login token for the whole app.
/// Pages read it with `context.watch<AuthProvider>()` or `context.read<AuthProvider>()`.
class AuthProvider extends ChangeNotifier {
  AuthProvider({http.Client? client}) : _client = client ?? http.Client();

  static const _tokenKey = 'auth_token';
  final http.Client _client;

  String? _token;
  String? get token => _token;
  bool get isLoggedIn => _token != null;

  /// Call once when the app starts, so a saved login comes back.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    notifyListeners();
  }

  /// Logs in with Django's POST /api/token/. Throws ApiException on failure.
  Future<void> login(String username, String password) async {
    final http.Response response;
    try {
      response = await _client.post(
        Uri.parse('${EventService.baseUrl}/api/token/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      );
    } catch (_) {
      throw ApiException('Could not reach the server. Check your connection.');
    }
    if (response.statusCode != 200) {
      throw ApiException('Wrong username or password.', statusCode: response.statusCode);
    }
    _token = (jsonDecode(response.body) as Map<String, dynamic>)['token'] as String;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, _token!);
    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    notifyListeners();
  }
}