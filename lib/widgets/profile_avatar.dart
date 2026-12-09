import 'package:material_ui/material_ui.dart';

import '../models/profile.dart';
import '../theme/app_theme.dart';

/// The round picture of a gardener. Without a photo it shows their initials
/// on the color the website gave them.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.profile, this.size = 80});

  final Profile profile;
  final double size;

  Color get _background {
    switch (profile.avatarColor) {
      case 'pink':
        return const Color(0xFFFFB8B9);
      case 'lilac':
        return const Color(0xFFD1D4FF);
      case 'yellow':
        return const Color(0xFFF5E5A8);
      default:
        return AppColors.brandSoft;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = profile.profilePicture.isNotEmpty;
    final initials = profile.initials.isNotEmpty
        ? profile.initials
        : (profile.displayName.isEmpty ? '?' : profile.displayName[0].toUpperCase());
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: _background,
      backgroundImage: hasPhoto ? NetworkImage(profile.profilePicture) : null,
      child: hasPhoto
          ? null
          : Text(
              initials,
              style: TextStyle(fontSize: size / 2.5, fontWeight: FontWeight.w800, color: AppColors.ink),
            ),
    );
  }
}
