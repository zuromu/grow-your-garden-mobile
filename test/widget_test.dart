import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/main.dart';
import 'package:grow_your_garden_mobile/screens/garden_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Garden tab renders the feed layout', (tester) async {
    await tester.pumpWidget(const GrowYourGardenApp());

    expect(find.byType(GardenPage), findsOneWidget);
    expect(find.text('Garden'), findsWidgets);
    expect(find.text('All'), findsOneWidget);
    expect(find.byIcon(Icons.add_circle), findsOneWidget);
  });

}
=======
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Garden Page opens successfully', (WidgetTester tester) async {
    // Launch the application
    await tester.pumpWidget(const GrowYourGardenApp());

    // Verify that the Garden Page is displayed
    expect(
      find.descendant(of: find.byType(GardenPage), matching: find.text('Garden')),
      findsOneWidget,
    );
    expect(find.text('Community garden'), findsOneWidget);

    // The tab bar makes the screen shorter, so scroll down to the card first.
    await tester.scrollUntilVisible(
      find.text('Plant of the week'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Plant of the week'), findsOneWidget);
>>>>>>> origin/main
  });
}