import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';
import '../services/profile_service.dart';

/// Holds the login token for the whole app.
/// Pages read it with `context.watch<AuthProvider>()` or `context.read<AuthProvider>()`.
class AuthProvider extends ChangeNotifier {
  AuthProvider({http.Client? client}) : _client = client ?? http.Client();

  static const _tokenKey = 'auth_token';
  final http.Client _client;

  String? _token;
  String? get token => _token;
  bool get isLoggedIn => _token != null;

  // False until load() has read the saved token, so a screen can wait
  // instead of flashing the guest view at someone who is logged in.
  bool _ready = false;
  bool get isReady => _ready;

  /// Call once when the app starts, so a saved login comes back.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var saved = prefs.getString(_tokenKey);
      // A saved token can die on the server (logged out elsewhere, database reset).
      // Check it once, before any screen uses it, so none gets stuck on "Invalid token".
      // Offline or a slow server keeps the login.
      if (saved != null) {
        try {
          final check = await _client
              .get(ProfileService().uri('/api/profile/'), headers: {'Authorization': 'Token $saved'})
              .timeout(const Duration(seconds: 4));
          if (check.statusCode == 401) {
            saved = null;
            await prefs.remove(_tokenKey);
          }
        } catch (_) {}
      }
      _token = saved;
    } finally {
      // Even if the saved login can't be read, stop waiting and show the guest view
      _ready = true;
      notifyListeners();
    }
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

  /// Logs out: tells the server to revoke the token, then forgets it on this
  /// phone. If the server cannot be reached the phone still logs out.
  Future<void> logout() async {
    final token = _token;
    if (token != null) {
      try {
        await AuthService(client: _client, token: token).logout();
      } catch (_) {
        // Offline or server error: the local logout below still happens.
      }
    }
    await _forgetToken();
  }

  /// Deletes the account on the server, then forgets the token like a logout.
  /// Throws ApiException; fieldErrors holds the message for password or confirm.
  Future<void> deleteAccount({required String password, required bool confirmed}) async {
    await ProfileService(client: _client, token: _token).deleteAccount(
      password: password,
      confirmed: confirmed,
    );
    await _forgetToken();
  }

  Future<void> _forgetToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    notifyListeners();
  }

  /// The server said 401: the saved token no longer works (for example it was
  /// revoked on another device). Forget it on this phone, no API call needed.
  Future<void> expireSession() async {
    if (_token == null) return;
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    notifyListeners();
  }
}
