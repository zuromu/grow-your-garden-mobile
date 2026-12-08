import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/question.dart';
import '../models/answer.dart';
import 'event_service.dart'; // for ApiException and baseUrl

/// A plant the user can pick for a question. (Not the same as PlantChoice in
/// event_service.dart, which has a slug instead of an id.)
class CommunityPlant {
  const CommunityPlant(this.id, this.name);

  final int id;
  final String name;
}

/// What the vote endpoint answers: the new state and the real count.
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

  Future<List<Question>> getQuestions({
    String query = '',
    String filter = 'latest',
  }) async {
    final response = await _send(
      () => _client.get(
        _uri('/community/api/v1/questions/', {
          'filter': filter,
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

  /// Answers for one question. filter is "most_helpful" or "newest".
  Future<List<Answer>> getAnswers(
    int questionId, {
    String filter = 'most_helpful',
  }) async {
    final response = await _send(
      () => _client.get(
        _uri('/community/api/v1/questions/$questionId/answers/', {
          'filter': filter,
        }),
        headers: _headers,
      ),
    );
    final data = jsonDecode(response.body) as List;
    return data
        .map((item) => Answer.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Posts an answer to a question. Returns the new answer.
  Future<Answer> createAnswer(int questionId, String body) async {
    final response = await _send(
      () => _client.post(
        _uri('/community/api/v1/questions/$questionId/answers/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'body': body}),
      ),
    );
    return Answer.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// The plants for the picker in the ask form. No login needed.
  Future<List<CommunityPlant>> getPlants() async {
    final response = await _send(
      () => _client.get(_uri('/community/api/v1/plants/'), headers: _headers),
    );
    final data = jsonDecode(response.body) as List;
    return data
        .map(
          (item) => CommunityPlant(item['id'] as int, item['name'] as String),
        )
        .toList();
  }

  /// Posts a new question. plantId is null when no plant is picked.
  Future<Question> createQuestion({
    required String title,
    required String body,
    int? plantId,
  }) async {
    final response = await _send(
      () => _client.post(
        _uri('/community/api/v1/questions/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'title': title, 'body': body, 'plant': plantId}),
      ),
    );
    return Question.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Toggles the vote: votes if you haven't, removes it if you have.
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

  /// Toggles your vote on an answer ("Helpful"). Same reply as voteQuestion.
  Future<VoteResult> voteAnswer(int id) async {
    final response = await _send(
      () => _client.post(
        _uri('/community/api/v1/answers/$id/vote/'),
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

  // One place for timeouts and errors, so every request behaves the same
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
    if (code == 409) {
      throw ApiException(
        _detail(response.body) ?? "That can't be changed right now.",
        statusCode: code,
      );
    }
    if (code == 404) {
      throw ApiException(
        "This question or answer isn't here anymore.",
        statusCode: code,
      );
    }
    if (code == 400) {
      throw ApiException(
        'Please check the form.',
        statusCode: code,
        fieldErrors: _fieldErrors(response.body),
      );
    }
    throw ApiException(
      'Something went wrong on the server. Try again.',
      statusCode: code,
    );
  }

  /// Edits a question. Only works while it has no answers.
  Future<Question> updateQuestion(
    int id, {
    required String title,
    required String body,
    int? plantId,
  }) async {
    final response = await _send(
      () => _client.patch(
        _uri('/community/api/v1/questions/$id/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'title': title, 'body': body, 'plant': plantId}),
      ),
    );
    return Question.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> deleteQuestion(int id) async {
    await _send(
      () => _client.delete(
        _uri('/community/api/v1/questions/$id/'),
        headers: _headers,
      ),
    );
  }

  Future<Answer> updateAnswer(int id, String body) async {
    final response = await _send(
      () => _client.patch(
        _uri('/community/api/v1/answers/$id/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'body': body}),
      ),
    );
    return Answer.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> deleteAnswer(int id) async {
    await _send(
      () => _client.delete(
        _uri('/community/api/v1/answers/$id/'),
        headers: _headers,
      ),
    );
  }

  // DRF answers a bad form with {"title": ["This field may not be blank."]}.
  // We keep the first message per field, so the form can show it under that field.
  Map<String, String> _fieldErrors(String body) {
    final errors = <String, String>{};
    try {
      final data = jsonDecode(body);
      if (data is Map) {
        data.forEach((key, value) {
          if (value is List && value.isNotEmpty) {
            errors[key as String] = value.first.toString();
          }
        });
      }
    } on FormatException {
      // Not JSON, so no field errors
    }
    return errors;
  }

  // DRF puts a plain message in {"detail": "..."}
  String? _detail(String body) {
    try {
      final data = jsonDecode(body);
      if (data is Map && data['detail'] is String) {
        return data['detail'] as String;
      }
    } on FormatException {
      // Not JSON
    }
    return null;
  }
}
