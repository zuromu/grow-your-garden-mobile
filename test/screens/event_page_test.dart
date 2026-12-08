import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/screens/events_page.dart';
import 'package:grow_your_garden_mobile/services/event_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const jsonHeaders = {'content-type': 'application/json'};

Map<String, dynamic> eventJson(String name) => {
      'id': name,
      'name': name,
      'description': 'd',
      'what_to_bring': '',
      'location': 'Menteng Urban Farm',
      'start_time': '2026-12-07T09:00:00+07:00',
      'end_time': '2026-12-07T12:00:00+07:00',
      'theme_plant': 'tomato',
      'theme_plant_name': 'Cherry tomato',
      'cover_photo_url': '',
      'host': 'ben',
      'status': 'open',
      'cover_url': '',
      'going_count': 27,
      'is_going': false,
    };

Widget app(MockClient client) =>
    MaterialApp(home: EventsPage(service: EventService(client: client)));

void main() {
  // Fake phone storage, so the offline cache works in tests
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('shows skeletons, then the event cards', (tester) async {
    await tester.pumpWidget(app(MockClient((request) async =>
        http.Response(jsonEncode([eventJson('Community Seed Swap')]), 200, headers: jsonHeaders))));
    expect(find.text('Community Seed Swap'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Community Seed Swap'), findsOneWidget);
    expect(find.text('Cherry tomato'), findsOneWidget);
    expect(find.text('27 going'), findsOneWidget);
  });

  testWidgets('empty list shows the host message', (tester) async {
    await tester.pumpWidget(app(MockClient((request) async => http.Response('[]', 200, headers: jsonHeaders))));
    await tester.pumpAndSettle();
    expect(find.text('No upcoming events yet'), findsOneWidget);
  });

  testWidgets('an error shows one sentence and Try again loads again', (tester) async {
    var calls = 0;
    await tester.pumpWidget(app(MockClient((request) async {
      calls++;
      if (calls == 1) throw http.ClientException('offline');
      return http.Response(jsonEncode([eventJson('Back online')]), 200, headers: jsonHeaders);
    })));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load events"), findsOneWidget);
    expect(find.textContaining('internet'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Back online'), findsOneWidget);
  });

  testWidgets('filter pill asks the API for that filter', (tester) async {
    final asked = <String>[];
    await tester.pumpWidget(app(MockClient((request) async {
      asked.add(request.url.queryParameters['filter']!);
      return http.Response('[]', 200, headers: jsonHeaders);
    })));
    await tester.pumpAndSettle();
    await tester.tap(find.text('This month'));
    await tester.pumpAndSettle();
    expect(asked, ['upcoming', 'month']);
    expect(find.text('Nothing this month'), findsOneWidget);
  });

  testWidgets('search with no results offers Clear search', (tester) async {
    await tester.pumpWidget(app(MockClient((request) async => http.Response('[]', 200, headers: jsonHeaders))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'zucchini');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('No events match "zucchini"'), findsOneWidget);
    await tester.tap(find.text('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('No upcoming events yet'), findsOneWidget);
  });

  testWidgets('My events while logged out asks to log in', (tester) async {
    await tester.pumpWidget(app(MockClient((request) async => http.Response('[]', 200, headers: jsonHeaders))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My events'));
    await tester.pumpAndSettle();
    expect(find.text('Log in to see your events'), findsOneWidget);
  });
  
  testWidgets('offline shows the events saved last time with a note', (tester) async {
    SharedPreferences.setMockInitialValues({
      'events_cache_upcoming': jsonEncode([eventJson('Saved Seed Swap')]),
    });
    await tester.pumpWidget(app(MockClient((request) async => throw http.ClientException('offline'))));
    await tester.pumpAndSettle();
    expect(find.text('Saved Seed Swap'), findsOneWidget);
    expect(find.textContaining("You're offline"), findsOneWidget);
    expect(find.text("Couldn't load events"), findsNothing);
  });

  testWidgets('phone shows one card per row, tablet shows two', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    Widget twoEvents() => app(MockClient((request) async => http.Response(
        jsonEncode([eventJson('Seed Swap'), eventJson('Harvest Day')]), 200,
        headers: jsonHeaders)));
    double top(String name) => tester.getTopLeft(find.text(name)).dy;

    tester.view.physicalSize = const Size(400, 2000); // phone
    await tester.pumpWidget(twoEvents());
    await tester.pumpAndSettle();
    expect(top('Harvest Day'), greaterThan(top('Seed Swap')));

    tester.view.physicalSize = const Size(1000, 2000); // tablet
    await tester.pumpAndSettle();
    expect(top('Harvest Day'), top('Seed Swap'));
  });

  testWidgets('the host opening their own event can edit and delete it', (tester) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/profile/') {
        return http.Response(jsonEncode({'username': 'ben'}), 200, headers: jsonHeaders);
      }
      if (request.url.path == '/events/api/SeedSwap/') {
        return http.Response(jsonEncode(eventJson('SeedSwap')), 200, headers: jsonHeaders);
      }
      return http.Response(jsonEncode([eventJson('SeedSwap')]), 200, headers: jsonHeaders);
    });
    await tester.pumpWidget(MaterialApp(home: EventsPage(service: EventService(token: 't', client: client))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SeedSwap'));
    await tester.pumpAndSettle();
    expect(find.text('Edit event'), findsOneWidget);
    expect(find.text('Delete event'), findsOneWidget);
  });
}
