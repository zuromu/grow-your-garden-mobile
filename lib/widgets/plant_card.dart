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
            SizedBox(height: 132, width: double.infinity, child: photo.isEmpty
              ? Container(color: AppColors.brandTint, child: const Icon(Icons.local_florist, size: 42, color: AppColors.brand))
              : Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(
                  color: AppColors.brandTint, child: const Icon(Icons.local_florist, size: 42, color: AppColors.brand))),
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
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AppColors.ink)),
              const SizedBox(height: 2),
              Text(plant.scientificName, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: AppColors.inkSoft, fontStyle: FontStyle.italic)),
              const SizedBox(height: 7),
              Wrap(spacing: 5, children: [
                _Tag(plant.difficulty.isEmpty ? 'Plant' : _title(plant.difficulty), color: plant.difficulty == 'medium' ? const Color(0xFFF3E8A8) : AppColors.brandTint),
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
    child: Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.ink)),
  );
}
