import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/profile_provider.dart';

void main() {
  // Plugins (the saved login) can only be read after Flutter has started
  WidgetsFlutterBinding.ensureInitialized();
  // One AuthProvider for the whole app. load() brings back a saved login,
  // and the router listens to it to follow login and logout.
  final auth = AuthProvider()..load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => ProfileProvider(auth: auth)),
      ],
      child: GrowYourGardenApp(router: createAppRouter(auth: auth)),
    ),
  );
}

class GrowYourGardenApp extends StatelessWidget {
  const GrowYourGardenApp({super.key, this.router});

  /// Tests can start the app without a session; the app itself passes one.
  final GoRouter? router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Grow Your Garden',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: router ?? appRouter,
      // Wait for the saved login before any tab loads its data, so liked posts
      // and RSVPs show right after reopening the app. Tests without an
      // AuthProvider skip the wait.
      builder: (context, child) {
        final auth = context.watch<AuthProvider?>();
        if (auth == null || auth.isReady) return child!;
        return const ColoredBox(
          color: AppColors.page,
          child: Center(child: Icon(Icons.spa, size: 56, color: AppColors.brand)),
        );
      },
    );
  }
}