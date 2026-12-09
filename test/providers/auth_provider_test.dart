import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/providers/auth_provider.dart';
import 'package:grow_your_garden_mobile/services/event_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a saved token the server rejects is dropped when the app starts', () async {
    SharedPreferences.setMockInitialValues({'auth_token': 'dead'});
    final auth = AuthProvider(client: MockClient((request) async => http.Response('{"detail":"Invalid token."}', 401)));
    await auth.load();
    expect(auth.isReady, true);
    expect(auth.isLoggedIn, false);
    expect((await SharedPreferences.getInstance()).getString('auth_token'), isNull);
  });

  test('a saved token is kept when the check fails for any other reason (offline)', () async {
    SharedPreferences.setMockInitialValues({'auth_token': 'good'});
    final auth = AuthProvider(client: MockClient((request) async => throw http.ClientException('offline')));
    await auth.load();
    expect(auth.token, 'good');
  });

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
    final reopened = AuthProvider(client: MockClient((_) async => http.Response('{}', 200)));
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

  test('register saves the token like a login', () async {
    final auth = AuthProvider(
      client: MockClient((request) async {
        expect(request.url.path, '/api/register/');
        return http.Response(jsonEncode({'token': 'new-token', 'user': {}}), 201);
      }),
    );

    await auth.register(
      username: 'ben',
      email: 'ben@mail.com',
      password: 'tomatoes123',
      confirmPassword: 'tomatoes123',
      agreed: true,
    );
    expect(auth.token, 'new-token');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), 'new-token');
  });

  test('load marks the provider ready', () async {
    SharedPreferences.setMockInitialValues({'auth_token': 'saved'});
    final auth = AuthProvider(client: MockClient((_) async => http.Response('{}', 200)));
    expect(auth.isReady, false);
    await auth.load();
    expect(auth.isReady, true);
    expect(auth.token, 'saved');
  });

  test('expireSession forgets the token without calling the server', () async {
    SharedPreferences.setMockInitialValues({'auth_token': 'old'});
    final auth = AuthProvider(client: MockClient((request) async => throw StateError('no calls expected')));
    await auth.load();

    await auth.expireSession();
    expect(auth.isLoggedIn, false);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), isNull);
  });

  test('logout still works when the server cannot be reached', () async {
    SharedPreferences.setMockInitialValues({'auth_token': 'old'});
    final auth = AuthProvider(client: MockClient((request) async => throw http.ClientException('offline')));
    await auth.load();

    await auth.logout();
    expect(auth.isLoggedIn, false);
  });

  test('deleteAccount logs out after the server agrees', () async {
    SharedPreferences.setMockInitialValues({'auth_token': 'old'});
    final auth = AuthProvider(
      client: MockClient((request) async {
        expect(request.method, 'DELETE');
        return http.Response('', 204);
      }),
    );
    await auth.load();

    await auth.deleteAccount(password: 'tomatoes123', confirmed: true);
    expect(auth.isLoggedIn, false);
  });

  test('a refused deleteAccount keeps the login', () async {
    SharedPreferences.setMockInitialValues({'auth_token': 'old'});
    final auth = AuthProvider(
      client: MockClient((request) async => http.Response(
            jsonEncode({'password': ["That password isn't right. Please try again."]}),
            400,
          )),
    );
    await auth.load();

    await expectLater(
      auth.deleteAccount(password: 'nope', confirmed: true),
      throwsA(isA<ApiException>()),
    );
    expect(auth.isLoggedIn, true);
  });
}
