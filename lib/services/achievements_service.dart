import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/achievements_overview.dart';
import '../models/goal.dart';
import 'event_service.dart' show EventService, ApiException;

class AchievementsService {
  AchievementsService({http.Client? client, this.token})
      : _client = client ?? http.Client();

  final http.Client _client;
  final String? token;

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      };

  // Django: /achievements/api/v1/achievements/ (goals/, goals/<id>/, goals/<id>/log/,
  // milestones/, milestones/<slug>/claim/)
  static const _base = '/achievements/api/v1/achievements';

  /// 1. Goals and milestones together (the API has two lists, no single overview)
  Future<AchievementsOverview> getOverview() async {
    final results = await Future.wait([
      _send(() => _client.get(_uri('$_base/goals/'), headers: _headers)),
      _send(() => _client.get(_uri('$_base/milestones/'), headers: _headers)),
    ]);
    return AchievementsOverview.fromJson({
      'goals': jsonDecode(results[0].body),
      'milestones': jsonDecode(results[1].body),
    });
  }

  Map<String, int>? _plantIds;

  /// The goal API wants the plant's id; the form picks a plant by name.
  Future<int> _plantId(String name) async {
    _plantIds ??= {
      for (final p in jsonDecode((await _send(() => _client.get(_uri('/community/api/v1/plants/'), headers: _headers))).body) as List)
        (p['name'] as String).toLowerCase(): (p['id'] as num).toInt(),
    };
    final id = _plantIds![name.toLowerCase()];
    if (id == null) throw ApiException('That plant is not in the plant list yet. Pick another one.');
    return id;
  }

  Map<String, dynamic> _goalBody(String title, String description, int targetValue, DateTime? deadline, int plantId) => {
        'title': title,
        'plant': plantId,
        'reason': description,
        'target': targetValue,
        'finish_by': deadline == null
            ? null
            : '${deadline.year.toString().padLeft(4, '0')}-${deadline.month.toString().padLeft(2, '0')}-${deadline.day.toString().padLeft(2, '0')}',
      };

  /// 2. New goal
  Future<Goal> createGoal({
    required String title,
    String description = '',
    required int targetValue,
    String unit = '',
    DateTime? deadline,
  }) async {
    final plantId = await _plantId(unit);
    final response = await _send(
      () => _client.post(
        _uri('$_base/goals/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode(_goalBody(title, description, targetValue, deadline, plantId)),
      ),
    );
    return Goal.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// 3. Edit goal
  Future<Goal> updateGoal(
    int goalId, {
    required String title,
    String description = '',
    required int targetValue,
    String unit = '',
    DateTime? deadline,
  }) async {
    final plantId = await _plantId(unit);
    final response = await _send(
      () => _client.patch(
        _uri('$_base/goals/$goalId/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode(_goalBody(title, description, targetValue, deadline, plantId)),
      ),
    );
    return Goal.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// 4. Delete goal
  Future<void> deleteGoal(int goalId) async {
    await _send(() => _client.delete(_uri('$_base/goals/$goalId/'), headers: _headers));
  }

  /// 5. Log progress (adds `increment` to the goal), then return the updated goal
  Future<Goal> logGoalProgress(int goalId, {int increment = 1}) async {
    await _send(
      () => _client.post(
        _uri('$_base/goals/$goalId/log/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'amount': increment}),
      ),
    );
    final response = await _send(() => _client.get(_uri('$_base/goals/$goalId/'), headers: _headers));
    return Goal.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// 6. Claim a milestone badge (by slug). An admin approves it on the website.
  Future<void> claimMilestone(String slug) async {
    await _send(() => _client.post(_uri('$_base/milestones/$slug/claim/'), headers: _headers));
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
    if (code == 409) {
      throw ApiException(
        _detail(response.body) ?? "That can't be changed right now.",
        statusCode: code,
      );
    }
    if (code == 404) {
      throw ApiException(
        'Achievements API endpoint was not found on the server (404).',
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
      // Abaikan jika bukan JSON
    }
    return errors;
  }

  String? _detail(String body) {
    try {
      final data = jsonDecode(body);
      if (data is Map && data['detail'] is String) {
        return data['detail'] as String;
      }
    } on FormatException {
      // Abaikan jika bukan JSON
    }
    return null;
  }
}
