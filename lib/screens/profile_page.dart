import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../widgets/motion.dart';
import 'package:provider/provider.dart';
import '../models/profile.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import '../router/routes.dart';
import '../services/event_service.dart';
import '../theme/app_theme.dart';
import '../services/garden_service.dart';
import '../widgets/circle_icon_button.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/segmented_pills.dart';
import '../widgets/state_message.dart';

const _streakYellow = Color(0xFFF5E5A8);

/// The You tab. Guests get a log in prompt, gardeners get their profile.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profiles = context.watch<ProfileProvider>();
    // First visit after logging in: fetch the profile once the frame is built.
    if (auth.isLoggedIn && profiles.status == ProfileStatus.idle) {
      Future.microtask(profiles.load);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('You'),
        actions: [
          if (auth.isLoggedIn)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: CircleIconButton(
                tooltip: 'Settings',
                icon: Icons.settings_outlined,
                onPressed: () => context.push(AppRoutes.settings),
              ),
            ),
        ],
      ),
      body: _body(context, auth, profiles),
    );
  }

  Widget _body(BuildContext context, AuthProvider auth, ProfileProvider profiles) {
    if (!auth.isReady) return const ProfileSkeleton();
    if (!auth.isLoggedIn) return const GuestProfile();
    final profile = profiles.profile;
    if (profile != null) {
      return RefreshIndicator(
        onRefresh: profiles.load,
        child: ProfileView(
          profile: profile,
          onEdit: () => context.push(AppRoutes.editProfile),
        ),
      );
    }
    if (profiles.status == ProfileStatus.error) {
      return ProfileError(message: profiles.error ?? 'Something went wrong.', onRetry: profiles.load);
    }
    return const ProfileSkeleton();
  }
}

/// One plain sentence and a Try again button.
class ProfileError extends StatelessWidget {
  const ProfileError({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: StateMessage(
          error: true,
          icon: Icons.cloud_off_outlined,
          title: "Couldn't load this profile",
          message: message,
          buttonLabel: 'Try again',
          onPressed: onRetry,
        ),
      ),
    );
  }
}

/// What a guest sees on the You tab.
class GuestProfile extends StatelessWidget {
  const GuestProfile({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.person_outline, size: 64, color: AppColors.brand),
            const SizedBox(height: 16),
            Text('Your garden profile', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Log in to see your posts and badges, and to keep plant collections.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: AppColors.inkSoft),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.push(AppRoutes.login),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: const Text('Log in'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.push(AppRoutes.register),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: const Text('Create an account'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grey blocks shaped like the real profile, while it loads.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget block(double width, double height, {double radius = 12}) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(color: AppColors.line.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(radius)),
        );
    return Shimmer(child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          block(double.infinity, 110, radius: 20),
          const SizedBox(height: 16),
          block(160, 24),
          const SizedBox(height: 8),
          block(240, 16),
          const SizedBox(height: 24),
          block(double.infinity, 80, radius: 20),
        ],
      ),
    ));
  }
}

/// A profile: banner, numbers, and the Posts, Badges and About tabs.
class ProfileView extends StatefulWidget {
  const ProfileView({super.key, required this.profile, this.onEdit});

  final Profile profile;

  /// Shown as the Edit profile button, only for the owner.
  final VoidCallback? onEdit;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  int _tab = 0;

  // TODO: read the streak from the API once the Profile model has it.
  int get _dayStreak => 0;

  Future<void> _share() async {
    final link = '${EventService.baseUrl}/profile/${widget.profile.username}/';
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link copied. Anyone with it can open your profile.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final text = Theme.of(context).textTheme;
    final meta = [
      '@${profile.username}',
      if (profile.location.isNotEmpty) profile.location,
      if (profile.joinedLabel.isNotEmpty) profile.joinedLabel,
    ].join(' · ');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _ProfileHeader(profile: profile),
        Text(profile.displayName, style: text.titleLarge),
        const SizedBox(height: 4),
        Text(meta, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
        const SizedBox(height: 8),
        Text(
          profile.bio.isEmpty
              ? (profile.isOwner ? 'Add a short bio so neighbors know what you grow.' : 'No bio yet.')
              : profile.bio,
          style: const TextStyle(fontSize: 16, color: AppColors.ink),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            if (widget.onEdit != null) ...[
              Expanded(
                child: FilledButton(
                  onPressed: widget.onEdit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: AppColors.brandSoft,
                    foregroundColor: AppColors.brand,
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  child: const Text('Edit profile'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: OutlinedButton(
                onPressed: _share,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: Colors.white,
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.ink, width: 1.5),
                ),
                child: const Text('Share profile'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(child: _Stat(value: profile.stats.posts, label: 'Posts')),
                Expanded(child: _Stat(value: profile.stats.badges, label: 'Badges')),
                Expanded(child: _Stat(value: _dayStreak, label: 'Day streak')),
              ],
            ),
          ),
        ),
        if (profile.isOwner) ...[
          const SizedBox(height: 16),
          _StreakCard(streak: _dayStreak),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.emoji_events_outlined, color: AppColors.brand),
              title: const Text('My goals & milestones'),
              subtitle: const Text('Track your goals and achievements'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.achievements),
            ),
          ),
        ],
        const SizedBox(height: 16),
        SegmentedPills(
          labels: const ['Posts', 'Badges', 'About'],
          selected: _tab,
          onChanged: (value) => setState(() => _tab = value),
        ),
        const SizedBox(height: 16),
        if (_tab == 0)
          // Only your own posts for now: the garden API can't filter by another gardener yet
          profile.isOwner ? const _MyPostsGrid() : const _EmptyCard(text: 'Garden posts show up here soon.')
        else if (_tab == 1)
          Column(
            children: [
              const _EmptyCard(text: 'Your badges, goals, and milestones live in Achievements.'),
              if (profile.isOwner) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => context.push(AppRoutes.achievements),
                  icon: const Icon(Icons.emoji_events_outlined),
                  label: const Text('View achievements'),
                ),
              ],
            ],
          )
        else
          _AboutCard(profile: profile),
      ],
    );
  }
}

/// Banner with the avatar overlapping its bottom left corner.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final Profile profile;

  static const _bannerHeight = 110.0;
  static const _overlap = 42.0;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: _bannerHeight,
      width: double.infinity,
      color: AppColors.brand.withValues(alpha: 0.15),
    );
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: profile.coverImage.isEmpty
                  ? placeholder
                  : Image.network(
                      profile.coverImage,
                      height: _bannerHeight,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => placeholder,
                    ),
            ),
            Positioned(
              left: 16,
              bottom: -_overlap,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).scaffoldBackgroundColor,
                ),
                child: ProfileAvatar(profile: profile, size: 76),
              ),
            ),
          ],
        ),
        const SizedBox(height: _overlap + 16),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('$value', style: Theme.of(context).textTheme.titleLarge),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
      ],
    );
  }
}

/// Yellow card with the streak count and the week so far.
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak});

  final int streak;

  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final checked = streak.clamp(0, 7);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: _streakYellow, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Row(
            children: [
              Text('$streak', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 40)),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('day streak', style: TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    Text('Check in tomorrow to keep it going.',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < _days.length; i++)
                Column(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < checked ? AppColors.brand : Colors.white,
                      ),
                      child: i < checked ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                    ),
                    const SizedBox(height: 4),
                    Text(_days[i], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(child: Text(text, style: const TextStyle(fontSize: 16, color: AppColors.inkSoft))),
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final rows = <MapEntry<String, String>>[
      if (profile.growingStyle.isNotEmpty) MapEntry('Growing style', profile.growingStyle),
      if (profile.favoritePlant != null) MapEntry('Favorite plant', profile.favoritePlant!.name),
      if (profile.location.isNotEmpty) MapEntry('Location', profile.location),
    ];
    if (rows.isEmpty) return const _EmptyCard(text: 'Nothing here yet.');
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final row in rows) ...[
              Text(row.key, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.inkSoft)),
              const SizedBox(height: 4),
              Text(row.value, style: const TextStyle(fontSize: 16, color: AppColors.ink)),
              if (row != rows.last) const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}
/// Your own garden posts as a 3-column photo grid (Figma 999:9728).
class _MyPostsGrid extends StatefulWidget {
  const _MyPostsGrid();

  @override
  State<_MyPostsGrid> createState() => _MyPostsGridState();
}

class _MyPostsGridState extends State<_MyPostsGrid> {
  late final Future<List<Map<String, dynamic>>> _posts =
      GardenService(token: context.read<AuthProvider>().token).getPosts('mine');

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _posts,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
        }
        final photos = [
          for (final post in snapshot.data ?? <Map<String, dynamic>>[])
            if ((post['photo_url'] ?? '').toString().isNotEmpty)
              post['photo_url'].toString().replaceFirst('http://', 'https://'),
        ];
        if (snapshot.hasError || photos.isEmpty) {
          return _EmptyCard(text: snapshot.hasError ? "Couldn't load your posts." : 'Your garden photos show up here.');
        }
        return GridView.count(
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final url in photos)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ColoredBox(
                  color: AppColors.brandTint,
                  child: Image.network(url, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox()),
                ),
              ),
          ],
        );
      },
    );
  }
}
