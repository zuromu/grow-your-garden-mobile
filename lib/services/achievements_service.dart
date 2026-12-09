import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/achievements_overview.dart';
import '../models/goal.dart';
import '../models/milestone.dart';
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

  /// 1. Ambil seluruh data achievements (goals, milestones, streak)
  Future<AchievementsOverview> getOverview() async {
    final response = await _send(
      () => _client.get(
        _uri('/achievements/api/v1/'),
        headers: _headers,
      ),
    );
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return AchievementsOverview.fromJson(data);
  }

  /// 2. Buat goal baru
  Future<Goal> createGoal({
    required String title,
    String description = '',
    required int targetValue,
    String unit = '',
    DateTime? deadline,
  }) async {
    final response = await _send(
      () => _client.post(
        _uri('/achievements/api/v1/goals/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'title': title,
          'description': description,
          'target_value': targetValue,
          if (unit.isNotEmpty) 'unit': unit,
          if (deadline != null) 'deadline': deadline.toIso8601String(),
        }),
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
    final response = await _send(
      () => _client.patch(
        _uri('/achievements/api/v1/goals/$goalId/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'title': title,
          'description': description,
          'target_value': targetValue,
          'unit': unit,
          'deadline': deadline?.toIso8601String(),
        }),
      ),
    );
    return Goal.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// 4. Hapus goal
  Future<void> deleteGoal(int goalId) async {
    await _send(
      () => _client.delete(
        _uri('/achievements/api/v1/goals/$goalId/'),
        headers: _headers,
      ),
    );
  }

  /// 5. Log progress pada goal (misal tambah +1 atau set nilai baru)
  Future<Goal> logGoalProgress(int goalId, {int increment = 1}) async {
    final response = await _send(
      () => _client.post(
        _uri('/achievements/api/v1/goals/$goalId/progress/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'increment': increment}),
      ),
    );
    return Goal.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// 6a. Claim hadiah goal yang sudah selesai
  Future<Goal> claimGoal(int goalId) async {
    final response = await _send(
      () => _client.post(
        _uri('/achievements/api/v1/goals/$goalId/claim/'),
        headers: _headers,
      ),
    );
    return Goal.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// 6b. Claim hadiah milestone yang sudah terbuka
  Future<Milestone> claimMilestone(int milestoneId) async {
    final response = await _send(
      () => _client.post(
        _uri('/achievements/api/v1/milestones/$milestoneId/claim/'),
        headers: _headers,
      ),
    );
    return Milestone.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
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
