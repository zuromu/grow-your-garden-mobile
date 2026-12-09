import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/screens/login_page.dart';
import 'package:grow_your_garden_mobile/services/event_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the close button lets a guest leave the login page', (tester) async {
    var closed = 0;
    await tester.pumpWidget(MaterialApp(home: LoginPage(onClose: () => closed++)));
    await tester.tap(find.byTooltip('Close'));
    expect(closed, 1);
  });

  testWidgets('empty fields show a sentence each and do not call the server', (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: LoginPage(onLogin: (username, password) async => calls++),
    ));

    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your username.'), findsOneWidget);
    expect(find.text('Please enter your password.'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('sends what was typed', (tester) async {
    String? sentUsername;
    String? sentPassword;
    await tester.pumpWidget(MaterialApp(
      home: LoginPage(onLogin: (username, password) async {
        sentUsername = username;
        sentPassword = password;
      }),
    ));

    await tester.enterText(find.byType(TextFormField).at(0), ' ben ');
    await tester.enterText(find.byType(TextFormField).at(1), 'tomatoes123');
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(sentUsername, 'ben');
    expect(sentPassword, 'tomatoes123');
  });

  testWidgets('shows the server sentence when login fails', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: LoginPage(onLogin: (username, password) async {
        throw ApiException('Wrong username or password. Please try again.');
      }),
    ));

    await tester.enterText(find.byType(TextFormField).at(0), 'ben');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong');
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Wrong username or password. Please try again.'), findsOneWidget);
  });

  testWidgets('shows the note it was opened with', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: LoginPage(initialMessage: 'Logged out. See you in the garden soon.'),
    ));
    expect(find.text('Logged out. See you in the garden soon.'), findsOneWidget);
  });
}
