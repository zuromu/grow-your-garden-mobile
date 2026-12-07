import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../screens/coming_soon_page.dart';
import '../screens/events_page.dart';
import '../screens/garden_page.dart';
import '../screens/login_page.dart';
import '../screens/register_page.dart';
import 'routes.dart';
import '../widgets/app_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/garden',
  routes: [
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => LoginPage(
        onLogin: (username, password) async {
          await context.read<AuthProvider>().login(username, password);
          if (context.mounted) context.go(AppRoutes.you);
        },
      ),
    ),
    GoRoute(
      path: AppRoutes.register,
      builder: (context, state) => RegisterPage(
        onRegister: (data) async {
          await context.read<AuthProvider>().register(
                username: data.username,
                email: data.email,
                password: data.password,
                confirmPassword: data.confirmPassword,
                agreed: data.agreed,
              );
          if (context.mounted) context.go(AppRoutes.you);
        },
      ),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/garden', builder: (context, state) => const GardenPage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/events', builder: (context, state) => const EventsPage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/plants',
            builder: (context, state) =>
                const ComingSoonPage(title: 'Plants', icon: Icons.local_florist),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/community',
            builder: (context, state) =>
                const ComingSoonPage(title: 'Community', icon: Icons.forum),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/you',
            builder: (context, state) =>
                const ComingSoonPage(title: 'You', icon: Icons.person),
          ),
        ]),
      ],
    ),
  ],
);