import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/main.dart';
import 'package:grow_your_garden_mobile/providers/auth_provider.dart';
import 'package:grow_your_garden_mobile/screens/garden_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Garden tab renders the feed layout', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: const GrowYourGardenApp(),
      ),
    );
    expect(find.byType(GardenPage), findsOneWidget);
    expect(find.text('Garden'), findsWidgets);
    expect(find.text('All'), findsOneWidget);
    expect(find.byIcon(Icons.add_circle), findsOneWidget);
  });
}
