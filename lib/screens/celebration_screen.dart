// lib/features/achievements/celebration_screen.dart
// Layar hijau "BADGE UNLOCKED" dan "GOAL COMPLETE" (layout identik, beda teks).
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CelebrationScreen extends StatelessWidget {
  final String eyebrow, title, message;
  final IconData icon;
  final VoidCallback? onShare;
  const CelebrationScreen({super.key, required this.eyebrow, required this.title,
      required this.message, required this.icon, this.onShare});

  factory CelebrationScreen.badgeUnlocked({required String badgeName, required String message,
          IconData icon = Icons.eco_outlined, VoidCallback? onShare}) =>
      CelebrationScreen(eyebrow: 'BADGE UNLOCKED', title: badgeName, message: message, icon: icon, onShare: onShare);

  factory CelebrationScreen.goalComplete({required String title, IconData icon = Icons.workspace_premium_outlined,
          VoidCallback? onShare}) =>
      CelebrationScreen(eyebrow: 'GOAL COMPLETE', title: title,
          message: 'You did it! Set a new goal whenever you are ready.', icon: icon, onShare: onShare);

  // (x, y, rotasi, lebar, tinggi, warna) — posisi dari Figma untuk lebar 390
  static const _pink = AppColors.pink, _butter = AppColors.butter, _lilac = Color(0xFFD1D4FF), _mint = AppColors.brandSoft;
  static const _confetti = <(double, double, double, double, double, Color)>[
    (6, 70, .79, 14, 8, _pink), (81, 123, .14, 8, 14, _butter), (152, 176, -.51, 8, 14, _lilac),
    (223, 229, .42, 8, 14, _mint), (294, 282, -.23, 8, 14, _pink), (365, 75, .70, 8, 14, _butter),
    (66, 128, .05, 8, 14, _lilac), (137, 181, -.59, 8, 14, _mint), (208, 234, .33, 8, 14, _pink),
    (279, 287, -.31, 8, 14, _butter), (350, 80, .61, 8, 14, _lilac), (51, 133, -.03, 8, 14, _mint),
    (122, 186, -.68, 8, 14, _pink), (193, 239, .24, 8, 14, _butter), (264, 292, -.40, 8, 14, _lilac),
    (335, 85, .52, 8, 14, _mint), (36, 138, -.12, 8, 14, _pink), (107, 191, -.77, 8, 14, _butter),
    (178, 244, .16, 8, 14, _lilac), (249, 297, -.49, 8, 14, _mint), (320, 90, .44, 8, 14, _pink),
    (21, 143, -.21, 8, 14, _butter),
  ];

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: AppColors.brandStrong,
      body: Stack(children: [
        // confetti (dekoratif) — diskalakan mengikuti lebar layar
        for (final c in _confetti)
          Positioned(
            left: c.$1 / 390 * w,
            top: c.$2,
            child: IgnorePointer(
              child: Transform.rotate(
                angle: c.$3,
                child: Container(width: c.$4, height: c.$5,
                    decoration: BoxDecoration(color: c.$6, borderRadius: BorderRadius.circular(2))),
              ),
            ),
          ),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 160, height: 160,
                  decoration: const BoxDecoration(color: AppColors.brandSoft, shape: BoxShape.circle),
                  child: Center(
                    child: Container(
                      width: 112, height: 112,
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(37)),
                      child: Icon(icon, size: 64, color: AppColors.brandStrong),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(eyebrow,
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(
                        color: AppColors.brandSoft, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: .88)),
                const SizedBox(height: 16),
                Text(title, textAlign: TextAlign.center,
                    style: AppText.display.copyWith(fontSize: 32, height: 1.19, color: Colors.white)),
                const SizedBox(height: 16),
                Text(message, textAlign: TextAlign.center, style: AppText.bodyLg.copyWith(color: Colors.white)),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity, height: 52,
                  child: TextButton(
                    onPressed: onShare,
                    style: TextButton.styleFrom(
                        backgroundColor: AppColors.brandSoft,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26))),
                    child: Text('Share', style: AppText.button.copyWith(color: AppColors.brandStrong)),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity, height: 52,
                  child: TextButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: Text('Done', style: AppText.button.copyWith(color: Colors.white)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}
