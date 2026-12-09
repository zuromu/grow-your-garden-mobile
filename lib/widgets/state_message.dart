import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Empty, error and "nothing here yet" states from the Figma kit.
/// big: a whole page is empty (80 circle, DM 20, text 14).
/// Otherwise an error or a state inside a page (72 circle, DM 24, text 16).
class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.buttonLabel,
    this.onPressed,
    this.big = false,
    this.error = false,
    this.circleColor,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? buttonLabel;
  final VoidCallback? onPressed;
  final bool big;
  // Errors get a yellow circle and a soft green "Try again" button
  final bool error;
  final Color? circleColor;

  @override
  Widget build(BuildContext context) {
    final circle = big ? 80.0 : 72.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: circle,
            height: circle,
            decoration: BoxDecoration(
              color: circleColor ?? (error ? const Color(0xFFF4E3A1) : AppColors.brandTint),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: big ? 36 : 32, color: AppColors.ink),
          ),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: titleFont, fontSize: big ? 20 : 24, height: big ? 1.3 : 1.35, color: AppColors.ink)),
          const SizedBox(height: 12),
          Text(message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: big ? 14 : 16, height: big ? 1.43 : 1.4, color: AppColors.inkSoft)),
          if (buttonLabel != null) ...[
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                backgroundColor: error ? AppColors.brandSoft : AppColors.brand,
                foregroundColor: error ? AppColors.brand : Colors.white,
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              child: Text(buttonLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Grey placeholder block for loading skeletons (#C1C8C1 at 60%).
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, required this.width, required this.height, this.radius = 8});
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.line.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}
