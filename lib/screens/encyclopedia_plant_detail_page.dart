import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/plant.dart';
import '../providers/auth_provider.dart';
import '../services/plant_service.dart';
import '../theme/app_theme.dart';
import '../widgets/encyclopedia_login_sheet.dart';

class EncyclopediaPlantDetailPage extends StatefulWidget {
  const EncyclopediaPlantDetailPage({super.key, required this.slug});
  final String slug;
  @override
  State<EncyclopediaPlantDetailPage> createState() => _EncyclopediaPlantDetailPageState();
}

class _EncyclopediaPlantDetailPageState extends State<EncyclopediaPlantDetailPage> {
  late final PlantService _service;
  late final Future<Plant> _plant;
  @override
  void initState() {
    super.initState();
    _service = PlantService(token: context.read<AuthProvider>().token);
    _plant = _service.getPlant(widget.slug);
  }

  Future<void> _save(Plant plant) async {
    var token = context.read<AuthProvider>().token;
    if (token == null) {
      final loggedIn = await ensureEncyclopediaLogin(context, 'save a plant');
      if (!loggedIn || !mounted) return;
      token = context.read<AuthProvider>().token;
    }
    if (token == null) return;
    final service = PlantService(token: token);
    try {
      final collections = await service.getCollections();
      if (!mounted) return;
      if (collections.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Create a collection first.')));
        return;
      }
      final selected = await showModalBottomSheet<int>(context: context, backgroundColor: AppColors.page,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (sheetContext) => SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Save to collection', style: Theme.of(context).textTheme.titleLarge), const SizedBox(height: 12),
            for (final collection in collections) ListTile(
              title: Text(collection['name']?.toString() ?? 'Collection'),
              subtitle: Text('${(collection['plants'] as List? ?? []).length} plants'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(sheetContext, (collection['id'] as num).toInt()),
            ),
          ],
        ))));
      if (selected == null || !mounted) return;
      await service.addPlant(selected, plant.slug);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Plant saved to your collection.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.page,
    body: FutureBuilder<Plant>(future: _plant, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError || !snapshot.hasData) return Center(child: Text(snapshot.error?.toString() ?? 'Plant not found'));
      final plant = snapshot.data!;
      final image = _service.imageUrl(plant.cardImageUrl.isNotEmpty ? plant.cardImageUrl : plant.imageUrl);
      return CustomScrollView(slivers: [
        SliverToBoxAdapter(child: SizedBox(height: 330, child: Stack(fit: StackFit.expand, children: [
          image.isEmpty ? Container(color: AppColors.brandTint) : Image.network(image, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: AppColors.brandTint, child: const Icon(Icons.spa, size: 60))),
          Positioned(left: 16, top: MediaQuery.paddingOf(context).top + 8, child: _CircleButton(icon: Icons.arrow_back, onTap: () => Navigator.pop(context))),
          Positioned(right: 16, top: MediaQuery.paddingOf(context).top + 8, child: _CircleButton(icon: Icons.share_outlined,
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Plant sharing is coming soon.')))),)
        ]))),
        SliverToBoxAdapter(child: Transform.translate(
          offset: const Offset(0, -22),
          child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, children: [
              _Tag(plant.categoryLabel, AppColors.brandTint),
              _Tag(plant.difficulty.isEmpty ? 'Plant' : _cap(plant.difficulty), const Color(0xFFF3E8A8)),
            ]),
            const SizedBox(height: 12),
            Text(plant.name, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 2),
            Text(plant.scientificName, style: const TextStyle(color: AppColors.inkSoft, fontStyle: FontStyle.italic)),
            const SizedBox(height: 16),
            Text(plant.description.isEmpty ? 'Learn how to care for ${plant.name} in your garden.' : plant.description,
              style: const TextStyle(color: AppColors.inkSoft, height: 1.5, fontSize: 13)),
            const SizedBox(height: 18),
            GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2,
              mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.45, children: [
                _CareTile(icon: Icons.wb_sunny_outlined, title: 'SUNLIGHT', value: _cap(plant.sunlight.replaceAll('_', ' '))),
                _CareTile(icon: Icons.water_drop_outlined, title: 'WATERING', value: plant.wateringEvery.isNotEmpty ? 'Every ${plant.wateringEvery}' : _cap(plant.watering)),
                _CareTile(icon: Icons.eco_outlined, title: 'CARE LEVEL', value: plant.difficulty.isEmpty ? '—' : _cap(plant.difficulty)),
                _CareTile(icon: Icons.calendar_month_outlined, title: 'CYCLE', value: _cap(plant.cycle)),
              ]),
            const SizedBox(height: 18),
            SizedBox(width: double.infinity, child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.brand, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15)),
              onPressed: () => _save(plant), child: const Text('Save to collection', style: TextStyle(fontWeight: FontWeight.w900)))),
          ]),
          ),
        )),
      ]);
    }),
  );
}

String _cap(String value) => value.isEmpty ? '—' : value.split(' ').map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap}); final IconData icon; final VoidCallback onTap;
  @override Widget build(BuildContext context) => Material(color: Colors.white, shape: const CircleBorder(), child: IconButton(onPressed: onTap, icon: Icon(icon, color: AppColors.ink)));
}
class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color); final String text; final Color color;
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)), child: Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)));
}
class _CareTile extends StatelessWidget {
  const _CareTile({required this.icon, required this.title, required this.value}); final IconData icon; final String title; final String value;
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(
    color: AppColors.brandTint, borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: AppColors.ink, size: 21), const SizedBox(height: 6),
        Text(title, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: AppColors.inkSoft)),
        const SizedBox(height: 3), Text(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.ink)),
      ]));
}
