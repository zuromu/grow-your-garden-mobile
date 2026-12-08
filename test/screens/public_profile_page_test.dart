import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/screens/public_profile_page.dart';
import 'package:grow_your_garden_mobile/services/profile_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../services/profile_service_test.dart' show jsonHeaders, profileJson;

Widget app(MockClient client) => MaterialApp(
      home: PublicProfilePage(username: 'gavrilagrows', service: ProfileService(client: client)),
    );

void main() {
  testWidgets('shows the gardener after the skeleton', (tester) async {
    await tester.pumpWidget(app(MockClient((request) async => http.Response(
          jsonEncode(profileJson({
            'username': 'gavrilagrows',
            'display_name': 'Gavrila Sarah',
            'initials': 'GS',
            'location': 'Menteng',
            'bio': 'Balcony tomatoes and too many chili plants.',
            'is_owner': false,
            'email': null,
            'created_at': '2026-02-10T08:00:00Z',
          })),
          200,
          headers: jsonHeaders,
        ))));

    await tester.pumpAndSettle();

    expect(find.text('Gavrila Sarah'), findsWidgets);
    expect(find.text('@gavrilagrows · Menteng · Joined February 2026'), findsOneWidget);
    expect(find.text('Balcony tomatoes and too many chili plants.'), findsOneWidget);
    // Someone else's profile has no Edit profile button.
    expect(find.text('Edit profile'), findsNothing);
  });

  testWidgets('a deleted gardener shows the friendly page', (tester) async {
    await tester.pumpWidget(app(MockClient((request) async =>
        http.Response(jsonEncode({'detail': 'Not found.'}), 404, headers: jsonHeaders))));

    await tester.pumpAndSettle();

    expect(find.text("This gardener isn't here anymore"), findsOneWidget);
    expect(find.text('Go to Garden'), findsOneWidget);
  });

  testWidgets('a server error offers Try again', (tester) async {
    await tester.pumpWidget(app(MockClient((request) async => http.Response('', 500))));

    await tester.pumpAndSettle();

    expect(find.text('Something went wrong. Please try again.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
