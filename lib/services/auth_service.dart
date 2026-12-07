import 'dart:convert';

import 'package:http/http.dart' as http;

import 'event_service.dart';

/// What login and register send back: the token and the signed in user's profile.
class AuthResult {
  const AuthResult({required this.token, required this.user});

  factory AuthResult.fromJson(Map<String, dynamic> json) => AuthResult(
        token: json['token'] as String,
        user: (json['user'] as Map<String, dynamic>?) ?? const {},
      );

  final String token;
  final Map<String, dynamic> user;
}

/// Talks to the account endpoints (/api/register/, /api/login/, /api/logout/)
/// in the Django repo. Errors come out as ApiException with one plain sentence.
class AuthService {
  AuthService({http.Client? client, this.token}) : client = client ?? http.Client();

  final http.Client client;
  // Login token, null when logged out
  final String? token;

  Map<String, String> get headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      };

  Uri uri(String path) => Uri.parse('${EventService.baseUrl}$path');

  /// POST /api/login/. The 400 messages say if the account is missing or the
  /// password is wrong.
  Future<AuthResult> login(String username, String password) async {
    final response = await _send(
      () => client.post(
        uri('/api/login/'),
        headers: headers,
        body: jsonEncode({'username': username, 'password': password}),
      ),
    );
    if (response.statusCode != 200) throw _errorFrom(response);
    return AuthResult.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// POST /api/register/. Field errors (username taken, weak password, ...)
  /// arrive in ApiException.fieldErrors, keyed username, email, password1,
  /// password2 and agree_terms.
  Future<AuthResult> register({
    required String username,
    required String email,
    required String password,
    required String confirmPassword,
    required bool agreed,
  }) async {
    final response = await _send(
      () => client.post(
        uri('/api/register/'),
        headers: headers,
        body: jsonEncode({
          'username': username,
          'email': email,
          'password1': password,
          'password2': confirmPassword,
          'agree_terms': agreed,
        }),
      ),
    );
    if (response.statusCode != 201) throw _errorFrom(response);
    return AuthResult.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// POST /api/logout/ revokes the token on the server. A 401 means it was
  /// already revoked, which is the result we wanted anyway.
  Future<void> logout() async {
    final response = await _send(() => client.post(uri('/api/logout/'), headers: headers));
    if (response.statusCode != 204 && response.statusCode != 401) throw _errorFrom(response);
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request();
    } catch (_) {
      throw ApiException('Could not reach the server. Check your connection.');
    }
  }

  /// Turns a Django error body into an ApiException. Field errors look like
  /// {"username": ["That username is taken."]}, and form wide errors like
  /// {"non_field_errors": ["Wrong username or password."]} or {"detail": "..."}.
  ApiException _errorFrom(http.Response response) {
    final status = response.statusCode;
    Object? body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {
      body = null;
    }
    if (body is Map<String, dynamic>) {
      final fields = <String, String>{};
      String? general;
      body.forEach((key, value) {
        final message = _firstMessage(value);
        if (message == null) return;
        if (key == 'non_field_errors' || key == 'detail') {
          general ??= message;
        } else {
          fields[key] = message;
        }
      });
      if (general != null || fields.isNotEmpty) {
        return ApiException(
          general ?? fields.values.first,
          statusCode: status,
          fieldErrors: fields,
        );
      }
    }
    if (status == 429) return ApiException('Too many tries. Please wait a moment.', statusCode: status);
    return ApiException('Something went wrong. Please try again.', statusCode: status);
  }

  String? _firstMessage(Object? value) {
    if (value is String) return value;
    if (value is List && value.isNotEmpty) return value.first.toString();
    return null;
  }
}
