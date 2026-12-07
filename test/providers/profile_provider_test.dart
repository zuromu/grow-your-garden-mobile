import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/providers/auth_provider.dart';
import 'package:grow_your_garden_mobile/providers/profile_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/profile_service_test.dart' show jsonHeaders, profileJson;

Future<AuthProvider> loggedInAuth() async {
  SharedPreferences.setMockInitialValues({'auth_token': 't0k3n'});
  // Logging out calls /api/logout/, so give the auth provider a fake server too.
  final auth = AuthProvider(client: MockClient((request) async => http.Response('', 204)));
  await auth.load();
  return auth;
}

void main() {
  test('load fills the profile', () async {
    final auth = await loggedInAuth();
    final provider = ProfileProvider(
      auth: auth,
      client: MockClient((request) async =>
          http.Response(jsonEncode(profileJson()), 200, headers: jsonHeaders)),
    );
    expect(provider.status, ProfileStatus.idle);
    await provider.load();
    expect(provider.status, ProfileStatus.ready);
    expect(provider.profile?.displayName, 'Ben');
  });

  test('a failed load keeps one plain sentence', () async {
    final auth = await loggedInAuth();
    final provider = ProfileProvider(
      auth: auth,
      client: MockClient((request) async => throw http.ClientException('offline')),
    );
    await provider.load();
    expect(provider.status, ProfileStatus.error);
    expect(provider.error, 'Could not reach the server. Check your connection.');
  });

  test('a 401 logs this phone out', () async {
    final auth = await loggedInAuth();
    final provider = ProfileProvider(
      auth: auth,
      client: MockClient((request) async =>
          http.Response(jsonEncode({'detail': 'Invalid token.'}), 401, headers: jsonHeaders)),
    );
    await provider.load();
    expect(auth.isLoggedIn, false);
  });

  test('update shows the saved profile', () async {
    final auth = await loggedInAuth();
    final provider = ProfileProvider(
      auth: auth,
      client: MockClient((request) async {
        expect(request.method, 'PATCH');
        return http.Response(jsonEncode(profileJson({'bio': 'New bio'})), 200, headers: jsonHeaders);
      }),
    );
    await provider.update({'bio': 'New bio'});
    expect(provider.profile?.bio, 'New bio');
  });

  test('logging out empties the profile', () async {
    final auth = await loggedInAuth();
    final provider = ProfileProvider(
      auth: auth,
      client: MockClient((request) async =>
          http.Response(jsonEncode(profileJson()), 200, headers: jsonHeaders)),
    );
    await provider.load();
    expect(provider.profile, isNotNull);

    await auth.logout();
    expect(provider.profile, isNull);
    expect(provider.status, ProfileStatus.idle);
  });
}
