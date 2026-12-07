import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';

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

  /// Logs in with Django's POST /api/login/. Throws ApiException with the
  /// server's sentence ("Wrong username or password. Please try again.").
  Future<void> login(String username, String password) async {
    final result = await AuthService(client: _client).login(username, password);
    await _saveToken(result.token);
  }

  /// Creates an account with POST /api/register/ and logs in with its token.
  /// Throws ApiException; fieldErrors holds the message for each field.
  Future<void> register({
    required String username,
    required String email,
    required String password,
    required String confirmPassword,
    required bool agreed,
  }) async {
    final result = await AuthService(client: _client).register(
      username: username,
      email: email,
      password: password,
      confirmPassword: confirmPassword,
      agreed: agreed,
    );
    await _saveToken(result.token);
  }

  Future<void> _saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    notifyListeners();
  }
}