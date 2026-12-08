import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/services/auth_service.dart';
import 'package:grow_your_garden_mobile/services/event_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const jsonHeaders = {'content-type': 'application/json'};

void main() {
  test('login sends the username and password and returns the token', () async {
    final service = AuthService(
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/login/');
        expect(jsonDecode(request.body), {'username': 'ben', 'password': 'tomatoes123'});
        return http.Response(
          jsonEncode({'token': 'abc', 'user': {'username': 'ben'}}),
          200,
          headers: jsonHeaders,
        );
      }),
    );
    final result = await service.login('ben', 'tomatoes123');
    expect(result.token, 'abc');
    expect(result.user['username'], 'ben');
  });

  test('login shows the sentence the server sent', () async {
    final service = AuthService(
      client: MockClient((request) async => http.Response(
            jsonEncode({'non_field_errors': ['An account with that username does not exist.']}),
            400,
            headers: jsonHeaders,
          )),
    );
    await expectLater(
      service.login('ghost', 'x'),
      throwsA(isA<ApiException>()
          .having((e) => e.message, 'message', 'An account with that username does not exist.')
          .having((e) => e.statusCode, 'statusCode', 400)),
    );
  });

  test('register sends the Django field names', () async {
    final service = AuthService(
      client: MockClient((request) async {
        expect(request.url.path, '/api/register/');
        expect(jsonDecode(request.body), {
          'username': 'ben',
          'email': 'ben@mail.com',
          'password1': 'tomatoes123',
          'password2': 'tomatoes123',
          'agree_terms': true,
        });
        return http.Response(jsonEncode({'token': 'new-token', 'user': {}}), 201, headers: jsonHeaders);
      }),
    );
    final result = await service.register(
      username: 'ben',
      email: 'ben@mail.com',
      password: 'tomatoes123',
      confirmPassword: 'tomatoes123',
      agreed: true,
    );
    expect(result.token, 'new-token');
  });

  test('register puts each error under its field', () async {
    final service = AuthService(
      client: MockClient((request) async => http.Response(
            jsonEncode({
              'username': ['That username is taken. Please pick another.'],
              'password1': ['This password is too common.'],
            }),
            400,
            headers: jsonHeaders,
          )),
    );
    try {
      await service.register(
        username: 'ben',
        email: 'ben@mail.com',
        password: 'password',
        confirmPassword: 'password',
        agreed: true,
      );
      fail('should have thrown');
    } on ApiException catch (error) {
      expect(error.fieldErrors['username'], 'That username is taken. Please pick another.');
      expect(error.fieldErrors['password1'], 'This password is too common.');
    }
  });

  test('logout sends the token', () async {
    final service = AuthService(
      token: 't0k3n',
      client: MockClient((request) async {
        expect(request.url.path, '/api/logout/');
        expect(request.headers['Authorization'], 'Token t0k3n');
        return http.Response('', 204);
      }),
    );
    await service.logout();
  });

  test('an unreachable server gives one plain sentence', () async {
    final service = AuthService(client: MockClient((request) async => throw http.ClientException('offline')));
    await expectLater(
      service.login('ben', 'x'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Could not reach the server. Check your connection.')),
    );
  });
}
