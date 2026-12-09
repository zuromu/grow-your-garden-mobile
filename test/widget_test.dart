import 'package:grow_your_garden_mobile/providers/auth_provider.dart';
import 'package:grow_your_garden_mobile/screens/garden_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the app opens on the Garden page with the tab bar', (WidgetTester tester) async {
    // main.dart provides AuthProvider above the app, so the test does too
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => AuthProvider()..load(),
      child: const GrowYourGardenApp(),
    ));
    // A splash shows until the saved login is read, then the tabs appear
    await tester.pump();
    await tester.pump();

    // The Garden page title and its filter chips
    expect(
      find.descendant(of: find.byType(GardenPage), matching: find.text('Garden')),
      findsOneWidget,
    );
    expect(find.text('Vegetables'), findsOneWidget);

    // The shared tab bar with every module
    expect(find.byType(NavigationBar), findsOneWidget);
    for (final tab in ['Events', 'Plants', 'Community', 'You']) {
      expect(find.text(tab), findsWidgets);
    }
  });
}
