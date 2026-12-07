import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/providers/auth_provider.dart';
import 'package:grow_your_garden_mobile/services/event_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('login saves the token and logout clears it', () async {
    final auth = AuthProvider(
      client: MockClient((request) async {
        if (request.url.path == '/api/logout/') return http.Response('', 204);
        expect(request.url.path, '/api/login/');
        return http.Response(jsonEncode({'token': 'abc123', 'user': {}}), 200);
      }),
    );

    await auth.login('ben', 'tomatoes');
    expect(auth.isLoggedIn, true);
    expect(auth.token, 'abc123');

    // A fresh provider finds the saved token, like reopening the app.
    final reopened = AuthProvider();
    await reopened.load();
    expect(reopened.token, 'abc123');

    await auth.logout();
    expect(auth.isLoggedIn, false);
    await reopened.load();
    expect(reopened.token, isNull);
  });

  test('wrong password throws and stays logged out', () async {
    final auth = AuthProvider(
      client: MockClient((request) async => http.Response(
            jsonEncode({'non_field_errors': ['Wrong username or password. Please try again.']}),
            400,
          )),
    );

    await expectLater(auth.login('ben', 'wrong'), throwsA(isA<ApiException>()));
    expect(auth.isLoggedIn, false);
  });
}