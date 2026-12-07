import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/question.dart';
import 'event_service.dart'; // for ApiException and baseUrl

/// What the vote endpoint answers: the new state and the real count
class VoteResult {
  const VoteResult({required this.voted, required this.voteCount});

  final bool voted;
  final int voteCount;
}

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
    final response = await _send(
      () => _client.get(
        _uri('/community/api/v1/questions/', {
          if (query.isNotEmpty) 'q': query,
        }),
        headers: _headers,
      ),
    );

    final data = jsonDecode(response.body) as List;
    return data
        .map((item) => Question.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<VoteResult> voteQuestion(int id) async {
    final response = await _send(
      () => _client.post(
        _uri('/community/api/v1/questions/$id/vote/'),
        headers: _headers,
      ),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return VoteResult(
      voted: data['voted'] as bool,
      voteCount: data['vote_count'] as int,
    );
  }

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${EventService.baseUrl}$path').replace(queryParameters: query);

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException(
        'The server is taking too long. Try again in a moment.',
      );
    } on http.ClientException {
      throw ApiException(
        "Couldn't reach the server. Check your internet connection.",
      );
    }
    final code = response.statusCode;
    if (code >= 200 && code < 300) return response;
    if (code == 401 || code == 403) {
      throw ApiException('Please log in first.', statusCode: code);
    }
    throw ApiException(
      'Something went wrong on the server. Try again.',
      statusCode: code,
    );
  }
}
