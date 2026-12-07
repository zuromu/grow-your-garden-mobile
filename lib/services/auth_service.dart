import 'package:http/http.dart' as http;

import 'event_service.dart';

/// Talks to the account endpoints (/api/register/, /api/login/, /api/logout/)
/// in the Django repo. Each call is added in its own commit.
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
}
