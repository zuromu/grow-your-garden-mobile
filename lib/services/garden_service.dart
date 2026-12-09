import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class GardenApiException implements Exception {
  GardenApiException(this.message, [this.statusCode]);
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class GardenService {
  GardenService({this.token, http.Client? client}) : _client = client ?? http.Client();

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://william-jesiel-growyourgarden.pws.cs.ui.ac.id',
  );
  final String? token;
  final http.Client _client;

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      };

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl$path').replace(queryParameters: query);

  Future<dynamic> _send(Future<http.Response> Function() call) async {
    late http.Response response;
    try {
      response = await call().timeout(const Duration(seconds: 20));
    } catch (_) {
      throw GardenApiException('Could not reach the Garden server.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Request failed (${response.statusCode}).';
      try {
        final json = jsonDecode(response.body);
        if (json is Map) {
          // DRF field errors are lists: {"caption": ["Please write a caption."]}
          message = (json['detail'] ??
                  json.values.expand((v) => v is List ? v : [v]).join(' '))
              .toString();
        }
      } catch (_) {}
      throw GardenApiException(message, response.statusCode);
    }
    if (response.statusCode == 204 || response.body.isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } catch (_) {
      throw GardenApiException('The server returned invalid JSON.');
    }
  }

  /// Posts for a filter. [plant] (a plant slug) keeps only posts tagged with that plant.
  Future<List<Map<String, dynamic>>> getPosts(String filter, {String plant = ''}) async {
    final data = await _send(() => _client.get(
        _uri('/garden/api/posts/', {'filter': filter, if (plant.isNotEmpty) 'plant': plant}),
        headers: _headers));
    return (data['posts'] as List)
        .map((p) => Map<String, dynamic>.from(p as Map))
        .toList();
  }

  Future<Map<String, dynamic>> getOverview() async =>
      Map<String, dynamic>.from(await _send(() => _client.get(
          _uri('/garden/api/overview/'), headers: _headers)) as Map);

  Future<List<Map<String, dynamic>>> getPlants() async {
    final result = await _send(
        () => _client.get(_uri('/garden/api/plants/'), headers: _headers));
    return (result as List)
        .map((p) => Map<String, dynamic>.from(p as Map))
        .toList();
  }

  Future<Map<String, dynamic>> getPost(String id) async =>
      Map<String, dynamic>.from(await _send(() => _client.get(
          _uri('/garden/api/posts/$id/'), headers: _headers)) as Map);

  Future<Map<String, dynamic>> savePost({
    String? id,
    required String caption,
    String? plantId,
    Uint8List? photoBytes,
    String? photoName,
    bool removePhoto = false,
  }) async {
    final request = http.MultipartRequest(
        id == null ? 'POST' : 'PATCH',
        _uri(id == null ? '/garden/api/posts/' : '/garden/api/posts/$id/'));
    request.headers.addAll(_headers);
    request.fields['caption'] = caption;
    request.fields['plant'] = plantId ?? '';
    if (removePhoto) request.fields['remove_photo'] = 'on';
    if (photoBytes != null) {
      request.files.add(http.MultipartFile.fromBytes(
        'photo_upload', photoBytes,
        filename: photoName ?? 'garden-photo.jpg',
      ));
    }
    final result = await _send(() async {
      final streamed = await _client.send(request).timeout(const Duration(seconds: 30));
      return http.Response.fromStream(streamed);
    });
    return Map<String, dynamic>.from(result as Map);
  }

  Future<void> deletePost(String id) async {
    await _send(() => _client.delete(_uri('/garden/api/posts/$id/'), headers: _headers));
  }

  Future<Map<String, dynamic>> setLike(String id, bool liked) async =>
      Map<String, dynamic>.from(await _send(() => _client.post(
          _uri('/garden/api/posts/$id/like/'),
          headers: {..._headers, 'Content-Type': 'application/json'},
          body: jsonEncode({'liked': liked}))) as Map);

  Future<List<Map<String, dynamic>>> getComments(String id) async {
    final result = await _send(() => _client.get(
        _uri('/garden/api/posts/$id/comments/'), headers: _headers));
    return (result as List)
        .map((c) => Map<String, dynamic>.from(c as Map))
        .toList();
  }

  Future<void> addComment(String id, String text) async {
    await _send(() => _client.post(_uri('/garden/api/posts/$id/comments/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'text': text})));
  }

  Future<void> deleteComment(int id) async {
    await _send(() => _client.delete(_uri('/garden/api/comments/$id/'), headers: _headers));
  }

  Future<void> setPlantOfWeek(String plantId) async {
    await _send(() => _client.post(_uri('/garden/api/overview/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'plant': plantId, 'short_line': ''})));
  }
}
