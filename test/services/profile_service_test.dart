import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/services/event_service.dart';
import 'package:grow_your_garden_mobile/services/profile_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const jsonHeaders = {'content-type': 'application/json'};

/// A profile the way GET /api/profile/ sends it. Pass overrides to change fields.
Map<String, dynamic> profileJson([Map<String, dynamic> overrides = const {}]) => {
      'username': 'ben',
      'email': 'ben@mail.com',
      'display_name': 'Ben',
      'initials': 'B',
      'bio': 'MMMMMM.... Tomatoes....',
      'location': 'South Jakarta',
      'favorite_plant': 3,
      'favorite_plant_detail': {'id': 3, 'name': 'Cherry Tomato', 'slug': 'cherry-tomato'},
      'growing_style': 'Balcony garden',
      'avatar_color': 'pink',
      'profile_picture': '',
      'cover_image': '',
      'is_owner': true,
      'stats': {'garden_posts': 12, 'appreciations': 40, 'achievements': 8, 'plants_growing': 0},
      'created_at': '2026-03-05T10:00:00Z',
      ...overrides,
    };

void main() {
  test('getMyProfile reads the profile and sends the token', () async {
    final service = ProfileService(
      token: 't0k3n',
      client: MockClient((request) async {
        expect(request.url.path, '/api/profile/');
        expect(request.headers['Authorization'], 'Token t0k3n');
        return http.Response(jsonEncode(profileJson()), 200, headers: jsonHeaders);
      }),
    );
    final profile = await service.getMyProfile();
    expect(profile.displayName, 'Ben');
    expect(profile.favoritePlant?.name, 'Cherry Tomato');
    expect(profile.stats.posts, 12);
    expect(profile.stats.badges, 8);
    expect(profile.joinedLabel, 'Joined March 2026');
    expect(profile.isOwner, true);
  });

  test('a gardener that does not exist gives a 404 error', () async {
    final service = ProfileService(
      client: MockClient((request) async {
        expect(request.url.path, '/api/profile/ghost/');
        return http.Response(jsonEncode({'detail': 'Not found.'}), 404, headers: jsonHeaders);
      }),
    );
    await expectLater(
      service.getProfile('ghost'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404)),
    );
  });

  test('updateProfile sends a PATCH with only the changes', () async {
    final service = ProfileService(
      token: 't',
      client: MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(jsonDecode(request.body), {'bio': 'Hello'});
        return http.Response(jsonEncode(profileJson({'bio': 'Hello'})), 200, headers: jsonHeaders);
      }),
    );
    final profile = await service.updateProfile({'bio': 'Hello'});
    expect(profile.bio, 'Hello');
  });

  test('updateProfile keeps field errors for the form', () async {
    final service = ProfileService(
      token: 't',
      client: MockClient((request) async => http.Response(
            jsonEncode({'picture_url': ['Please paste a full image link, starting with https://']}),
            400,
            headers: jsonHeaders,
          )),
    );
    try {
      await service.updateProfile({'picture_url': 'http://x'});
      fail('should have thrown');
    } on ApiException catch (error) {
      expect(error.fieldErrors['picture_url'], startsWith('Please paste a full image link'));
    }
  });

  test('deleteAccount sends the password and confirm', () async {
    final service = ProfileService(
      token: 't',
      client: MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(jsonDecode(request.body), {'password': 'tomatoes123', 'confirm': true});
        return http.Response('', 204);
      }),
    );
    await service.deleteAccount(password: 'tomatoes123', confirmed: true);
  });

  test('deleteAccount with the wrong password says so under the password', () async {
    final service = ProfileService(
      token: 't',
      client: MockClient((request) async => http.Response(
            jsonEncode({'password': ["That password isn't right. Please try again."]}),
            400,
            headers: jsonHeaders,
          )),
    );
    try {
      await service.deleteAccount(password: 'nope', confirmed: true);
      fail('should have thrown');
    } on ApiException catch (error) {
      expect(error.fieldErrors['password'], "That password isn't right. Please try again.");
    }
  });
}
