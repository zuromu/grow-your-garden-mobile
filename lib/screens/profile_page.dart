import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/profile.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import '../router/routes.dart';
import '../services/event_service.dart';
import '../theme/app_theme.dart';
import '../widgets/profile_avatar.dart';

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
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.push(AppRoutes.settings),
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
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          block(80, 80, radius: 40),
          const SizedBox(height: 16),
          block(160, 24),
          const SizedBox(height: 8),
          block(240, 16),
          const SizedBox(height: 24),
          Row(children: [Expanded(child: block(double.infinity, 72, radius: 20)), const SizedBox(width: 12), Expanded(child: block(double.infinity, 72, radius: 20)), const SizedBox(width: 12), Expanded(child: block(double.infinity, 72, radius: 20))]),
        ],
      ),
    );
  }
}

/// A profile: header, numbers, and the Posts, Badges and About tabs.
class ProfileView extends StatefulWidget {
  const ProfileView({super.key, required this.profile, this.onEdit});

  final Profile profile;

  /// Shown as the Edit profile button, only for the owner.
  final VoidCallback? onEdit;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  int _tab = 2;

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
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ProfileAvatar(profile: profile),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile.displayName, style: text.titleLarge),
                  const SizedBox(height: 4),
                  Text(meta, style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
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
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  child: const Text('Edit profile'),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: OutlinedButton(
                onPressed: _share,
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: const Text('Share profile'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _StatCard(value: profile.stats.posts, label: 'Posts')),
            const SizedBox(width: 12),
            Expanded(child: _StatCard(value: profile.stats.badges, label: 'Badges')),
            const SizedBox(width: 12),
            Expanded(child: _StatCard(value: profile.stats.appreciations, label: 'Likes')),
          ],
        ),
        const SizedBox(height: 16),
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 0, label: Text('Posts')),
            ButtonSegment(value: 1, label: Text('Badges')),
            ButtonSegment(value: 2, label: Text('About')),
          ],
          selected: {_tab},
          onSelectionChanged: (value) => setState(() => _tab = value.first),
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

class _StatCard extends StatelessWidget {
  const _StatCard({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Text('$value', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
          ],
        ),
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
