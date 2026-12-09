import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/circle_icon_button.dart';
import 'package:provider/provider.dart';

import '../models/profile.dart';
import '../providers/auth_provider.dart';
import '../services/event_service.dart' show ApiException;
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import 'profile_page.dart';

/// Another gardener's profile, opened from a post, a comment or a link.
class PublicProfilePage extends StatefulWidget {
  const PublicProfilePage({super.key, required this.username, this.service});

  final String username;

  /// Tests pass a service with a fake server. The app builds its own.
  final ProfileService? service;

  @override
  State<PublicProfilePage> createState() => _PublicProfilePageState();
}

class _PublicProfilePageState extends State<PublicProfilePage> {
  Profile? _profile;
  String? _error;
  bool _notFound = false;
  bool _loading = true;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Load once, not again every time a provider above changes.
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final service = widget.service ?? ProfileService(token: context.read<AuthProvider>().token);
    try {
      final profile = await service.getProfile(widget.username);
      if (!mounted) return;
      setState(() => _profile = profile);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _notFound = error.statusCode == 404;
        _error = error.message;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_notFound) return const _GardenerGone();
    return Scaffold(
      // Figma 999:10614: just a back button, the name shows in the profile itself
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: 56,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: CircleIconButton(
            icon: Icons.chevron_left,
            tooltip: 'Back',
            onPressed: () => Navigator.maybePop(context),
          ),
        ),
      ),
      body: _loading
          ? const ProfileSkeleton()
          : _profile != null
              ? ProfileView(profile: _profile!)
              : ProfileError(message: _error ?? 'Something went wrong.', onRetry: _load),
    );
  }
}

class _GardenerGone extends StatelessWidget {
  const _GardenerGone();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.eco_outlined, size: 64, color: AppColors.brand),
              const SizedBox(height: 16),
              Text("This gardener isn't here anymore", textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                'The account may have been deleted. You can still look around the garden.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.inkSoft),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go('/garden'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: const Text('Go to Garden'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
