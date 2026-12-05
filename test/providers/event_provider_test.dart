import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/providers/events_provider.dart';
import 'package:grow_your_garden_mobile/services/event_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../screens/event_page_test.dart' show eventJson, jsonHeaders;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('load fills the events and stops loading', () async {
    final provider = EventsProvider(() => EventService(
          client: MockClient((request) async =>
              http.Response(jsonEncode([eventJson('Seed Swap')]), 200, headers: jsonHeaders)),
        ));
    expect(provider.loading, true);
    await provider.load();
    expect(provider.loading, false);
    expect(provider.events.single.name, 'Seed Swap');
    expect(provider.error, isNull);
  });

  test('a failed load keeps the error for the page to show', () async {
    final provider = EventsProvider(() => EventService(
          client: MockClient((request) async => throw http.ClientException('offline')),
        ));
    await provider.load();
    expect(provider.loading, false);
    expect(provider.error, isA<ApiException>());
  });

  test('an old slow answer does not overwrite a newer search', () async {
    final slow = Completer<http.Response>();
    var calls = 0;
    final provider = EventsProvider(() => EventService(
          client: MockClient((request) {
            calls++;
            if (calls == 1) return slow.future;
            return Future.value(http.Response('[]', 200, headers: jsonHeaders));
          }),
        ));

    final first = provider.load(); // slow
    await provider.setQuery('basil'); // fast, no results
    slow.complete(http.Response(jsonEncode([eventJson('Old answer')]), 200, headers: jsonHeaders));
    await first;

    expect(provider.query, 'basil');
    expect(provider.events, isEmpty);
  });
  test('offline shows the list saved last time', () async {
    var online = true;
    final provider = EventsProvider(() => EventService(
          client: MockClient((request) async {
            if (!online) throw http.ClientException('offline');
            return http.Response(jsonEncode([eventJson('Seed Swap')]), 200, headers: jsonHeaders);
          }),
        ));
    await provider.load(); // online: saves the list
    online = false;
    await provider.load(); // offline: shows the saved list

    expect(provider.offline, true);
    expect(provider.error, isNull);
    expect(provider.events.single.name, 'Seed Swap');
  });

  test('a server error is not hidden behind the saved list', () async {
    var calls = 0;
    final provider = EventsProvider(() => EventService(
          client: MockClient((request) async {
            calls++;
            if (calls == 1) return http.Response(jsonEncode([eventJson('Seed Swap')]), 200, headers: jsonHeaders);
            return http.Response(jsonEncode({'detail': 'Server error'}), 500, headers: jsonHeaders);
          }),
        ));
    await provider.load();
    await provider.load();

    expect(provider.offline, false);
    expect(provider.error, isA<ApiException>());
  });
}