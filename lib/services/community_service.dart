import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/question.dart';
import 'event_service.dart'; // for ApiException and baseUrl

/// Talks to the Community API (/community/api/v1/) in the Django repo.
class CommunityService {
  CommunityService({http.Client? client, this.token})
    : _client = client ?? http.Client();

  final http.Client _client;
  // Login token, null when logged out
  final String? token;

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Token $token',
  };

  Future<List<Question>> getQuestions({String query = ''}) async {
    final response = await _get('/community/api/v1/questions/', {
      if (query.isNotEmpty) 'q': query,
    });

    final data = jsonDecode(response.body) as List;
    return data
        .map((item) => Question.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<http.Response> _get(String path, [Map<String, String>? query]) async {
    final uri = Uri.parse('${EventService.baseUrl}$path')
        .replace(queryParameters: query);
    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException(
        'The server is taking too long. Try again in a moment.',
      );
    } on http.ClientException {
      throw ApiException(
        "Couldn't reach the server. Check your internet connection.",
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Something went wrong on the server. Try again.',
        statusCode: response.statusCode,
      );
    }
    return response;
  }
}
