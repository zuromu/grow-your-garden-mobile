import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/profile.dart';
import '../providers/profile_provider.dart';
import '../services/event_service.dart' show ApiException;
import '../services/plant_service.dart';
import '../theme/app_theme.dart';
import '../widgets/circle_icon_button.dart';

/// Pick, change or remove your favorite plant. Tapping a plant saves it.
class FavoritePlantPage extends StatefulWidget {
  const FavoritePlantPage({super.key, this.service});

  /// Tests pass a service with a fake server. The app builds its own.
  final PlantService? service;

  @override
  State<FavoritePlantPage> createState() => _FavoritePlantPageState();
}

class _FavoritePlantPageState extends State<FavoritePlantPage> {
  final _search = TextEditingController();
  List<PlantRef> _plants = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final plants = await (widget.service ?? PlantService()).getPlantRefs();
      if (!mounted) return;
      setState(() => _plants = plants);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } on PlantApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<PlantRef> get _visible {
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return _plants;
    return _plants.where((plant) => plant.name.toLowerCase().contains(query)).toList();
  }

  /// Saves the plant, or removes the favorite when [plant] is null.
  Future<void> _choose(PlantRef? plant) async {
    if (_saving) return;
    final messenger = ScaffoldMessenger.of(context);
    final profiles = context.read<ProfileProvider>();
    setState(() => _saving = true);
    try {
      await profiles.update({'favorite_plant': plant?.id});
      messenger.showSnackBar(SnackBar(
        content: Text(plant == null ? 'Favorite plant removed.' : '${plant.name} is your favorite plant now.'),
      ));
      if (mounted) context.pop();
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = context.watch<ProfileProvider>().profile?.favoritePlant;
    return Scaffold(
      // Same header as Settings: round back button and a small bold title
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: 56,
        titleSpacing: 12,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: CircleIconButton(icon: Icons.chevron_left, tooltip: 'Back', onPressed: () => Navigator.maybePop(context)),
        ),
        title: const Text('Favorite plant', style: TextStyle(fontFamily: bodyFont, fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              // The soft green pill search used on Plants and Events
              decoration: InputDecoration(
                hintText: 'Search plants',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.brandTint,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: AppColors.brand)),
              ),
            ),
          ),
          if (current != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _saving ? null : () => _choose(null),
                  icon: const Icon(Icons.close),
                  label: const Text('Remove favorite plant'),
                ),
              ),
            ),
          Expanded(child: _content(current)),
        ],
      ),
    );
  }

  Widget _content(PlantRef? current) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              FilledButton(onPressed: _load, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }
    final plants = _visible;
    if (plants.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('No plants match your search.', style: TextStyle(fontSize: 16, color: AppColors.inkSoft)),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => setState(_search.clear),
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: plants.length,
      itemBuilder: (context, index) {
        final plant = plants[index];
        final selected = plant.id == current?.id;
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          color: selected ? AppColors.brandTint : AppColors.surface,
          child: ListTile(
            leading: const Icon(Icons.local_florist_outlined, color: AppColors.brand),
            title: Text(plant.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            trailing: selected ? const Icon(Icons.check_circle, color: AppColors.brand) : null,
            onTap: _saving ? null : () => _choose(plant),
          ),
        );
      },
    );
  }
}
