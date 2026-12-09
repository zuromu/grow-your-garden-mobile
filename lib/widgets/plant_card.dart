import 'package:material_ui/material_ui.dart';
import 'motion.dart';

import '../models/plant.dart';
import '../services/plant_service.dart';
import '../theme/app_theme.dart';

/// Butter yellow from the Figma kit, used for Medium tags.
const butter = Color(0xFFF5E5A8);

class PlantCard extends StatelessWidget {
  const PlantCard({super.key, required this.plant, required this.service, required this.onTap});
  final Plant plant;
  final PlantService service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final photo = service.imageUrl(plant.cardImageUrl.isNotEmpty ? plant.cardImageUrl : plant.imageUrl);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: AppColors.line)),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            // Hero: the photo flies into the plant page
            ClipRRect(borderRadius: BorderRadius.circular(14), child: Container(height: 150, width: double.infinity, color: AppColors.brandTint, child: Hero(tag: 'plant-photo-${plant.slug}', child: photo.isEmpty
              ? Container(color: AppColors.brandTint, child: const Icon(Icons.local_florist, size: 42, color: AppColors.brand))
              : Image.network(photo, fit: BoxFit.cover,
                  // Soft green while it downloads, then the photo fades in
                  frameBuilder: (context, child, frame, sync) => sync ? child : AnimatedOpacity(
                    opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 250), curve: Curves.easeOut, child: child),
                  loadingBuilder: (context, child, progress) => progress == null ? child : Container(color: AppColors.brandTint),
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.brandTint, child: const Icon(Icons.local_florist, size: 42, color: AppColors.brand)))),
            )),
            Positioned(right: 6, top: 6, child: Material(color: Colors.white, shape: const CircleBorder(),
              child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: const SizedBox(width: 36, height: 36,
                child: Icon(Icons.bookmark_border, color: AppColors.ink, size: 24, semanticLabel: 'Save to a collection'))))),
          ]),
          Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 0), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(plant.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: AppColors.ink)),
              const SizedBox(height: 2),
              Text(plant.scientificName, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, fontStyle: FontStyle.italic)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                if (plant.difficulty.isNotEmpty) switch (plant.difficulty) {
                  'medium' => const _Tag('Medium', color: butter),
                  'hard' => const _Tag('Hard', color: Color(0xFFFFB8B9)),
                  _ => _Tag(_title(plant.difficulty), color: AppColors.brandTint, text: AppColors.brand),
                },
                _Tag(plant.categoryLabel, color: AppColors.page, text: AppColors.inkSoft),
              ]),
            ],
          )),
        ])),
      ),
    );
  }

  static String _title(String value) => value[0].toUpperCase() + value.substring(1);
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, {required this.color, this.text = AppColors.ink});
  final String label;
  final Color color;
  final Color text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
    child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: text)),
  );
}

/// A grey card in the shape of a PlantCard, shown while the list loads.
class PlantCardSkeleton extends StatelessWidget {
  const PlantCardSkeleton({super.key});
  @override
  Widget build(BuildContext context) {
    Widget bar(double width) => Container(height: 12, width: width, margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(color: AppColors.brandTint, borderRadius: BorderRadius.circular(6)));
    return Shimmer(child: Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(height: 150, decoration: BoxDecoration(color: AppColors.brandTint, borderRadius: BorderRadius.circular(14))),
        Padding(padding: const EdgeInsets.fromLTRB(10, 2, 10, 14), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [bar(100), bar(70), bar(90)])),
      ]),
    ));
  }
}
