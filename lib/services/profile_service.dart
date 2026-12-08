import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../models/profile.dart';
import 'api_errors.dart';
import 'event_service.dart';

/// Talks to /api/profile/ in the Django repo.
class ProfileService {
  ProfileService({http.Client? client, this.token}) : client = client ?? http.Client();

  final http.Client client;
  // Login token, null when logged out
  final String? token;

  Map<String, String> get headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      };

  Uri uri(String path) => Uri.parse('${EventService.baseUrl}$path');

  /// GET /api/profile/ is my own profile and needs the token.
  Future<Profile> getMyProfile() => _get('/api/profile/');

  /// GET /api/profile/username/ is public. A 404 means the gardener is gone.
  Future<Profile> getProfile(String username) =>
      _get('/api/profile/${Uri.encodeComponent(username)}/');

  /// PATCH /api/profile/ changes only the fields sent, like
  /// {"bio": "...", "growing_style": "Balcony garden"}. Field errors arrive in
  /// ApiException.fieldErrors under the same names.
  Future<Profile> updateProfile(Map<String, dynamic> changes) async {
    final response = await _send(
      () => client.patch(uri('/api/profile/'), headers: headers, body: jsonEncode(changes)),
    );
    if (response.statusCode != 200) throw apiErrorFrom(response);
    return Profile.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// PATCH /api/profile/ with optional image files using multipart/form-data.
  /// Django accepts picture_file and banner_file alongside ordinary fields.
  Future<Profile> updateProfileWithImages({
    Map<String, dynamic> changes = const {},
    XFile? picture,
    XFile? banner,
  }) async {
    final request = http.MultipartRequest('PATCH', uri('/api/profile/'));
    request.headers.addAll({
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Token $token',
    });

    changes.forEach((key, value) {
      request.fields[key] = value.toString();
    });

    if (picture != null) {
      request.files.add(http.MultipartFile.fromBytes(
        'picture_file',
        await picture.readAsBytes(),
        filename: picture.name,
      ));
    }
    if (banner != null) {
      request.files.add(http.MultipartFile.fromBytes(
        'banner_file',
        await banner.readAsBytes(),
        filename: banner.name,
      ));
    }

    try {
      final streamed = await client.send(request);
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode != 200) throw apiErrorFrom(response);
      return Profile.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Could not reach the server. Check your connection.');
    }
  }

  /// DELETE /api/profile/ deletes the account for good. The server wants the
  /// password and confirm: true. Wrong password or an unticked box come back
  /// in ApiException.fieldErrors as "password" and "confirm".
  Future<void> deleteAccount({required String password, required bool confirmed}) async {
    final response = await _send(
      () => client.delete(
        uri('/api/profile/'),
        headers: headers,
        body: jsonEncode({'password': password, 'confirm': confirmed}),
      ),
    );
    if (response.statusCode != 204) throw apiErrorFrom(response);
  }

  Future<Profile> _get(String path) async {
    final response = await _send(() => client.get(uri(path), headers: headers));
    if (response.statusCode != 200) throw apiErrorFrom(response);
    return Profile.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request();
    } catch (_) {
      throw ApiException('Could not reach the server. Check your connection.');
    }
  }
}
