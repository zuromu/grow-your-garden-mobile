import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/profile.dart';
import 'api_errors.dart';
import 'event_service.dart';

/// Reads the shared plant list from the Encyclopedia API
/// (/encyclopedia/api/v1/plants/). It is public, so no token is needed.
/// The profile API wants a plant's id, which this list has.
class PlantService {
  PlantService({http.Client? client}) : client = client ?? http.Client();

  final http.Client client;

  Future<List<PlantRef>> getPlants() async {
    final http.Response response;
    try {
      response = await client.get(
        Uri.parse('${EventService.baseUrl}/encyclopedia/api/v1/plants/'),
        headers: {'Accept': 'application/json'},
      );
    } catch (_) {
      throw ApiException('Could not reach the server. Check your connection.');
    }
    if (response.statusCode != 200) throw apiErrorFrom(response);
    final data = jsonDecode(response.body) as List<dynamic>;
    return data.map((item) => PlantRef.fromJson(item as Map<String, dynamic>)).toList();
  }
}
