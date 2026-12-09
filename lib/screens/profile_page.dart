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
import '../widgets/profile_avatar.dart';

const _softGreen = Color(0xFFC3F5BA);
const _streakYellow = Color(0xFFF4E4A6);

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
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.tune),
                style: IconButton.styleFrom(backgroundColor: Colors.white),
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
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: AppColors.inkSoft),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: AppColors.ink)),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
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
          block(double.infinity, 130, radius: 16),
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
        Text(meta, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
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
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: _softGreen,
                    foregroundColor: AppColors.brand,
                  ),
                  child: const Text('Edit profile'),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: OutlinedButton(
                onPressed: _share,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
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
            padding: const EdgeInsets.symmetric(vertical: 16),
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
        ],
        const SizedBox(height: 16),
        _TabPills(
          labels: const ['Posts', 'Badges', 'About'],
          selected: _tab,
          onChanged: (value) => setState(() => _tab = value),
        ),
        const SizedBox(height: 16),
        if (_tab == 0)
          const _EmptyCard(text: 'Garden posts show up here soon.')
        else if (_tab == 1)
          const _EmptyCard(text: 'Badges show up here soon.')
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

  static const _bannerHeight = 130.0;
  static const _overlap = 48.0;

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
              borderRadius: BorderRadius.circular(16),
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
                child: ProfileAvatar(profile: profile),
              ),
            ),
          ],
        ),
        const SizedBox(height: _overlap + 12),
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
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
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
                    Text('day streak', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    SizedBox(height: 2),
                    Text('Check in tomorrow to keep it going.', style: TextStyle(fontSize: 13, color: AppColors.ink)),
                  ],
                ),
              ),
              const Icon(Icons.wb_sunny_outlined, color: AppColors.ink),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < _days.length; i++)
                Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < checked ? AppColors.brand : Colors.white,
                      ),
                      child: i < checked ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                    ),
                    const SizedBox(height: 4),
                    Text(_days[i], style: const TextStyle(fontSize: 12, color: AppColors.ink)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Light green pill with a white pill under the selected tab.
class _TabPills extends StatelessWidget {
  const _TabPills({required this.labels, required this.selected, required this.onChanged});

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.brand.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: i == selected ? FontWeight.w800 : FontWeight.w500,
                      color: i == selected ? AppColors.ink : AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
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