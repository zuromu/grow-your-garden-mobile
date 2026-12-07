import 'package:material_ui/material_ui.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';

void main() {
  runApp(
    // One AuthProvider for the whole app. load() brings back a saved login.
    ChangeNotifierProvider(
      create: (_) => AuthProvider()..load(),
      child: const GrowYourGardenApp(),
    ),
  );
}

class GrowYourGardenApp extends StatelessWidget {
  const GrowYourGardenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Grow Your Garden',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: appRouter,
    );
  }
}