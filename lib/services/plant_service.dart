import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/plant.dart';
import 'event_service.dart';
import '../models/profile.dart';

class PlantApiException implements Exception {
  const PlantApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

/// Calls the Django encyclopedia API. The endpoint lives under /encyclopedia/api/v1/.
class PlantService {
  PlantService({http.Client? client, this.token}) : _client = client ?? http.Client();

  final http.Client _client;
  final String? token;
  String get baseUrl => EventService.baseUrl;

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=UTF-8',
        if (token != null) 'Authorization': 'Token $token',
      };

  Uri _uri(String path, [Map<String, String>? query]) =>
    Uri.parse('$baseUrl$path').replace(
      queryParameters: (query != null && query.isNotEmpty) ? query : null,
    );

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const PlantApiException('The encyclopedia is taking too long to respond.');
    } on http.ClientException {
      throw const PlantApiException('Could not reach the encyclopedia server. Check your connection.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Request failed (${response.statusCode}).';
      try {
        final data = jsonDecode(response.body);
        if (data is Map && data['detail'] != null) {
          message = data['detail'].toString();
        } else if (data is Map && data.isNotEmpty) {
          // Field errors, like {"name": ["Collection name cannot exceed 100 characters."]}
          message = data.values.expand((v) => v is List ? v : [v]).join(' ');
        }
      } catch (_) {}
      throw PlantApiException(message, statusCode: response.statusCode);
    }
    if (response.statusCode == 204 || response.body.isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const PlantApiException('The server returned invalid data.');
    }
  }

  Future<List<Plant>> getPlants({String category = 'all', String difficulty = '', String query = ''}) async {
    final params = <String, String>{
      if (category != 'all' && category.isNotEmpty) 'category': category,
      if (difficulty.isNotEmpty) 'difficulty': difficulty,
      if (query.trim().isNotEmpty) 'q': query.trim(),
    };
    final data = await _send(() => _client.get(
      _uri('/encyclopedia/api/v1/plants/', params), headers: _headers,
    ));
    return (data as List).map((item) => Plant.fromJson(Map<String, dynamic>.from(item as Map))).toList();
  }

  Future<Plant> getPlant(String slug) async {
    final data = await _send(() => _client.get(_uri('/encyclopedia/api/v1/plants/$slug/'), headers: _headers));
    return Plant.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<List<Map<String, dynamic>>> getCollections() async {
    final data = await _send(() => _client.get(_uri('/encyclopedia/api/v1/collections/'), headers: _headers));
    return (data as List).map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<Map<String, dynamic>> createCollection(String name) async {
    final data = await _send(() => _client.post(_uri('/encyclopedia/api/v1/collections/'),
      headers: _headers, body: jsonEncode({'name': name})));
    return Map<String, dynamic>.from(data as Map);
  }

  Future<void> deleteCollection(int id) async {
    await _send(() => _client.delete(_uri('/encyclopedia/api/v1/collections/$id/'), headers: _headers));
  }

  Future<void> addPlant(int collectionId, String slug) async {
    await _send(() => _client.post(
      _uri('/encyclopedia/api/v1/collections/$collectionId/plants/$slug/'), headers: _headers,
    ));
  }

  Future<List<PlantRef>> getPlantRefs() async {
    final data = await _send(
      () => _client.get(_uri('/encyclopedia/api/v1/plants/'), headers: _headers),
    );
    return (data as List<dynamic>)
        .map((item) => PlantRef.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  String imageUrl(String path) {
    if (path.isEmpty) return '';
    final uri = Uri.parse(path);
    return uri.hasScheme ? path : Uri.parse(baseUrl).resolve(path).toString();
  }
}
