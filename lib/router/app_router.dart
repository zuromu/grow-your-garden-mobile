import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../screens/coming_soon_page.dart';
import '../screens/community_page.dart';
import '../screens/events_page.dart';
import '../screens/garden_page.dart';
import '../screens/encyclopedia_main_page.dart';
import '../screens/encyclopedia_plant_detail_page.dart';
import '../screens/encyclopedia_plant_collection_page.dart';
import '../widgets/app_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/garden',
  routes: [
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
                  const ComingSoonPage(title: 'You', icon: Icons.person),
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
