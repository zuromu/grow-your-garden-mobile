import 'package:material_ui/material_ui.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const GrowYourGardenApp());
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