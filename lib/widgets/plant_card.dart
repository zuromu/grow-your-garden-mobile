import 'package:material_ui/material_ui.dart';

import '../models/plant.dart';
import '../services/plant_service.dart';
import '../theme/app_theme.dart';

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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: AppColors.line)),
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            // Hero: the photo flies into the plant page
            SizedBox(height: 132, width: double.infinity, child: Hero(tag: 'plant-photo-${plant.slug}', child: photo.isEmpty
              ? Container(color: AppColors.brandTint, child: const Icon(Icons.local_florist, size: 42, color: AppColors.brand))
              : Image.network(photo, fit: BoxFit.cover,
                  // Soft green while it downloads, then the photo fades in
                  frameBuilder: (context, child, frame, sync) => sync ? child : AnimatedOpacity(
                    opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 250), curve: Curves.easeOut, child: child),
                  loadingBuilder: (context, child, progress) => progress == null ? child : Container(color: AppColors.brandTint),
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.brandTint, child: const Icon(Icons.local_florist, size: 42, color: AppColors.brand)))),
            ),
            Positioned(right: 8, top: 8, child: Container(
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: IconButton(visualDensity: VisualDensity.compact, onPressed: onTap,
                icon: const Icon(Icons.bookmark_border, color: AppColors.ink, size: 21)),
            )),
          ]),
          Padding(padding: const EdgeInsets.fromLTRB(10, 8, 10, 10), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(plant.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: AppColors.ink)),
              const SizedBox(height: 2),
              Text(plant.scientificName, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, fontStyle: FontStyle.italic)),
              const SizedBox(height: 7),
              Wrap(spacing: 5, children: [
                _Tag(plant.difficulty.isEmpty ? 'Plant' : _title(plant.difficulty), color: switch (plant.difficulty) {
                  'medium' => const Color(0xFFF3E8A8),
                  'hard' => const Color(0xFFFFB8B9),
                  _ => AppColors.brandTint,
                }),
                _Tag(plant.categoryLabel, color: AppColors.brandTint),
              ]),
            ],
          )),
        ]),
      ),
    );
  }

  static String _title(String value) => value[0].toUpperCase() + value.substring(1);
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, {required this.color});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
    child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.ink)),
  );
}

/// A grey card in the shape of a PlantCard, shown while the list loads.
class PlantCardSkeleton extends StatelessWidget {
  const PlantCardSkeleton({super.key});
  @override
  Widget build(BuildContext context) {
    Widget bar(double width) => Container(height: 12, width: width, margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(color: AppColors.brandTint, borderRadius: BorderRadius.circular(6)));
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(height: 132, color: AppColors.brandTint),
        Padding(padding: const EdgeInsets.fromLTRB(10, 2, 10, 14), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [bar(100), bar(70), bar(90)])),
      ]),
    );
  }
}
