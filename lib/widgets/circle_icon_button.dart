import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// White 40px round button from the Figma headers (back, share, options).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, required this.onPressed, this.tooltip});

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox(
          width: 40,
          height: 40,
          child: IconButton(
            onPressed: onPressed,
            tooltip: tooltip,
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.ink),
            icon: Icon(icon, size: 24),
          ),
        ),
      );
}
