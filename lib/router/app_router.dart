import 'package:material_ui/material_ui.dart' show WidgetsBinding;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';

import '../screens/community_page.dart';
import '../screens/achievements_screen.dart';
import '../screens/events_page.dart';
import '../screens/delete_account_page.dart';
import '../screens/edit_profile_page.dart';
import '../screens/favorite_plant_page.dart';
import '../screens/garden_page.dart';
import '../screens/login_page.dart';
import '../screens/profile_page.dart';
import '../screens/public_profile_page.dart';
import '../screens/register_page.dart';
import '../screens/settings_page.dart';
import 'routes.dart';
import '../screens/encyclopedia_main_page.dart';
import '../screens/encyclopedia_plant_detail_page.dart';
import '../screens/encyclopedia_plant_collection_page.dart';
import '../widgets/app_shell.dart';

/// The app's routes. Pass the AuthProvider so the router follows the session:
/// someone who logs in leaves the login and register pages for the You tab.
/// Guests can browse every tab, so nothing else is blocked.
/// Pass as `extra` when pushing the login page to come back after logging in.
const loginAndComeBack = 'login-and-come-back';

GoRouter createAppRouter({AuthProvider? auth}) => GoRouter(
  initialLocation: '/garden',
  refreshListenable: auth,
  redirect: (context, state) {
    final onAuthPage = state.matchedLocation == AppRoutes.login ||
        state.matchedLocation == AppRoutes.register;
    // Login opened from a "Log in to ..." sheet comes back to that screen instead
    if (auth != null && auth.isLoggedIn && onAuthPage && state.extra != loginAndComeBack) return AppRoutes.you;
    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.achievements,
      builder: (context, state) => const AchievementsScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => LoginPage(
        onClose: () => context.canPop() ? context.pop() : context.go('/garden'),
        initialMessage: state.extra is String && state.extra != loginAndComeBack ? state.extra as String : null,
        onLogin: (username, password) async {
          // Grab the router first: logging in rebuilds this page, so `context` is gone afterwards
          final router = GoRouter.of(context);
          final comeBack = state.extra == loginAndComeBack;
          await context.read<AuthProvider>().login(username, password);
          // Logging in makes the router refresh; let that finish first, or it puts this page back
          await WidgetsBinding.instance.endOfFrame;
          if (comeBack && router.canPop()) {
            router.pop();
          } else {
            router.go(AppRoutes.you);
          }
        },
      ),
    ),
    GoRoute(
      path: AppRoutes.register,
      builder: (context, state) => RegisterPage(
        onClose: () => context.canPop() ? context.pop() : context.go('/garden'),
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
    GoRoute(path: AppRoutes.settings, builder: (context, state) => const SettingsPage()),
    GoRoute(
      path: AppRoutes.profilePattern,
      builder: (context, state) => PublicProfilePage(username: state.pathParameters['username']!),
    ),
    GoRoute(
      path: AppRoutes.editProfile,
      builder: (context, state) {
        final profile = context.read<ProfileProvider>().profile;
        // Opened with no profile loaded (a reload on web, say): back to the You tab.
        if (profile == null) return const ProfilePage();
        return EditProfilePage(profile: profile);
      },
    ),
    GoRoute(path: AppRoutes.favoritePlant, builder: (context, state) => const FavoritePlantPage()),
    GoRoute(
      path: AppRoutes.deleteAccount,
      builder: (context, state) => DeleteAccountPage(
        onDelete: (password, confirmed) async {
          await context.read<AuthProvider>().deleteAccount(password: password, confirmed: confirmed);
          if (context.mounted) {
            context.go(
              AppRoutes.login,
              extra: "Your account is gone. You're always welcome back in the garden.",
            );
          }
        },
      ),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/garden',
              builder: (context, state) => const GardenPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/events',
              builder: (context, state) => const EventsPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/plants',
              builder: (context, state) => const EncyclopediaMainPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/community',
              builder: (context, state) => const CommunityPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/you',
              builder: (context, state) =>
                  const ProfilePage(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(path: '/encyclopedia/plants/:slug', builder: (context, state) =>
      EncyclopediaPlantDetailPage(slug: state.pathParameters['slug']!)),
    GoRoute(path: '/encyclopedia/collections', builder: (context, state) =>
      const EncyclopediaPlantCollectionPage()),
  ],
);

final appRouter = createAppRouter();
