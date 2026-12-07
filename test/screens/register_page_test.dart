import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/screens/register_page.dart';
import 'package:grow_your_garden_mobile/services/event_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // The form is taller than the default test screen.
  void tallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  Future<void> fillValid(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).at(0), 'ben');
    await tester.enterText(find.byType(TextFormField).at(1), 'ben@mail.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'tomatoes123');
    await tester.enterText(find.byType(TextFormField).at(3), 'tomatoes123');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
  }

  testWidgets('an empty form shows what is missing and sends nothing', (tester) async {
    tallScreen(tester);
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: RegisterPage(onRegister: (data) async => calls++),
    ));

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter a username.'), findsOneWidget);
    expect(find.text('Please enter your email.'), findsOneWidget);
    expect(find.text('Please enter a password.'), findsOneWidget);
    expect(find.text('Please type your password again.'), findsOneWidget);
    expect(find.text('Please agree to be a kind neighbor to join.'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('passwords that differ are caught before the server', (tester) async {
    tallScreen(tester);
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: RegisterPage(onRegister: (data) async => calls++),
    ));

    await fillValid(tester);
    await tester.enterText(find.byType(TextFormField).at(3), 'tomatoes124');
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text("The two passwords don't match."), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('a valid form is sent', (tester) async {
    tallScreen(tester);
    RegisterData? sent;
    await tester.pumpWidget(MaterialApp(
      home: RegisterPage(onRegister: (data) async => sent = data),
    ));

    await fillValid(tester);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(sent?.username, 'ben');
    expect(sent?.email, 'ben@mail.com');
    expect(sent?.agreed, true);
  });

  testWidgets('server errors show under their field', (tester) async {
    tallScreen(tester);
    await tester.pumpWidget(MaterialApp(
      home: RegisterPage(onRegister: (data) async {
        throw ApiException(
          'That username is taken. Please pick another.',
          statusCode: 400,
          fieldErrors: {'username': 'That username is taken. Please pick another.'},
        );
      }),
    ));

    await fillValid(tester);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('That username is taken. Please pick another.'), findsOneWidget);
  });
}
