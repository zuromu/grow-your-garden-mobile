import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../router/routes.dart';
import '../theme/app_theme.dart';
import '../widgets/circle_icon_button.dart';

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
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: 56,
        titleSpacing: 12,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: CircleIconButton(
            icon: Icons.chevron_left,
            tooltip: 'Back',
            onPressed: () => Navigator.maybePop(context),
          ),
        ),
        title: const Text('Settings', style: TextStyle(fontFamily: bodyFont, fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
        children: [
          if (loggedIn) ...[
            _Group(label: 'ACCOUNT', rows: [
              _Row(icon: Icons.person_outline, label: 'Edit profile', onTap: () => context.push(AppRoutes.editProfile)),
              _Row(icon: Icons.local_florist_outlined, label: 'Favorite plant', onTap: () => context.push(AppRoutes.favoritePlant)),
            ]),
            const SizedBox(height: 24),
          ],
          _Group(label: 'ABOUT', rows: [
            _Row(
              icon: Icons.info_outline,
              label: 'About Grow Your Garden',
              // Flutter's about box: app name, version and the open source licenses
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'Grow Your Garden',
                applicationVersion: 'version 1.0',
                applicationIcon: const Icon(Icons.spa, color: AppColors.brand, size: 40),
                applicationLegalese: 'Made by Group 1 KKI for Platform-Based Development, Universitas Indonesia.',
              ),
            ),
          ]),
          if (loggedIn) ...[
            const SizedBox(height: 24),
            _Group(rows: [
              _Row(icon: Icons.logout, label: 'Log out', danger: true, onTap: () => _confirmLogout(context)),
              _Row(
                icon: Icons.delete_outline,
                label: 'Delete account',
                danger: true,
                onTap: () => context.push(AppRoutes.deleteAccount),
              ),
            ]),
          ],
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'Grow Your Garden · version 1.0 · Group 1 KKI',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF9AACA2)),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small caps label and one white card holding its rows (Figma 999:10850).
class _Group extends StatelessWidget {
  const _Group({this.label, required this.rows});

  final String? label;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null) ...[
            Text(
              label!,
              style: const TextStyle(fontSize: 11, height: 14 / 11, fontWeight: FontWeight.w800, color: AppColors.inkSoft),
            ),
            const SizedBox(height: 8),
          ],
          Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias, child: Column(children: rows)),
        ],
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, this.onTap, this.danger = false});

  final IconData icon;
  final String label;
  final bool danger;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = danger ? const Color(0xFFC9343F) : AppColors.ink;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(width: 14),
            Expanded(child: Text(label, style: TextStyle(fontSize: 16, height: 1.5, color: color))),
            if (onTap != null) const Icon(Icons.chevron_right, size: 24, color: AppColors.ink),
          ],
        ),
      ),
    );
  }
}
