import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../router/routes.dart';
import '../theme/app_theme.dart';

/// Settings, opened from the You tab. Rows are added as their pages arrive.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You can log back in any time. Your posts, events and badges stay.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Log out')),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    await context.read<AuthProvider>().logout();
    if (context.mounted) {
      context.go(AppRoutes.login, extra: 'Logged out. See you in the garden soon.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<AuthProvider>().isLoggedIn;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (loggedIn) ...[
            const _SectionLabel('ACCOUNT'),
            _Row(icon: Icons.edit_outlined, label: 'Edit profile', onTap: () => context.push(AppRoutes.editProfile)),
            _Row(icon: Icons.local_florist_outlined, label: 'Favorite plant', onTap: () => context.push(AppRoutes.favoritePlant)),
            const SizedBox(height: 8),
          ],
          const _SectionLabel('ABOUT'),
          const _Row(icon: Icons.info_outline, label: 'About Grow Your Garden'),
          if (loggedIn) ...[
            const SizedBox(height: 16),
            _Row(icon: Icons.logout, label: 'Log out', onTap: () => _confirmLogout(context)),
            _Row(
              icon: Icons.delete_outline,
              label: 'Delete account',
              color: AppColors.danger,
              onTap: () => context.push(AppRoutes.deleteAccount),
            ),
          ],
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'Grow Your Garden · version 1.0 · Group 1 KKI',
              style: TextStyle(fontSize: 12, color: AppColors.inkSoft),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        child: Text(
          text,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.inkSoft),
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, this.onTap, this.color = AppColors.brand});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color == AppColors.danger ? color : AppColors.ink)),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
