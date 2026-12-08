import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../models/plant.dart';
import '../providers/auth_provider.dart';
import '../providers/plants_provider.dart';
import '../services/plant_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plant_card.dart';

class EncyclopediaMainPage extends StatefulWidget {
  const EncyclopediaMainPage({super.key});
  @override
  State<EncyclopediaMainPage> createState() => _EncyclopediaMainPageState();
}

class _EncyclopediaMainPageState extends State<EncyclopediaMainPage> {
  late final PlantService _service;
  late final PlantsProvider _plants;
  late Future<List<Map<String, dynamic>>> _collectionsFuture;
  String? _collectionToken;
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _service = PlantService(token: context.read<AuthProvider>().token);
    _plants = PlantsProvider(_service)..load();
    _collectionsFuture = Future.value(<Map<String, dynamic>>[]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = Provider.of<AuthProvider>(context).token;
    if (token != _collectionToken) {
      _collectionToken = token;
      _collectionsFuture = token == null
          ? Future.value(<Map<String, dynamic>>[])
          : PlantService(token: token).getCollections();
    }
  }

  void _searchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _plants.setQuery(value));
  }

  Future<void> _refresh() async {
    final token = context.read<AuthProvider>().token;
    await _plants.load();
    if (!mounted) return;
    setState(() => _collectionsFuture = token == null
        ? Future.value(<Map<String, dynamic>>[])
        : PlantService(token: token).getCollections());
    await _collectionsFuture;
  }

  @override
  void dispose() { _debounce?.cancel(); _search.dispose(); _plants.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: _plants,
    child: Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        title: const Text('Plants'),
        backgroundColor: AppColors.page,
        actions: [IconButton(onPressed: () => context.push('/encyclopedia/collections'),
          icon: const Icon(Icons.bookmark_border, color: AppColors.brand, size: 28))],
      ),
      body: RefreshIndicator(onRefresh: _refresh, child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          TextField(controller: _search, onChanged: _searchChanged,
            decoration: InputDecoration(hintText: 'Search plants, like "basil"', prefixIcon: const Icon(Icons.search),
              filled: true, fillColor: AppColors.brandTint, contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none))),
          const SizedBox(height: 12),
          Consumer<PlantsProvider>(builder: (context, state, _) => SingleChildScrollView(
            scrollDirection: Axis.horizontal, child: Row(children: [
              for (final entry in PlantsProvider.categories.entries) ...[
                _FilterPill(label: entry.value, selected: state.category == entry.key,
                  onTap: () => state.setCategory(entry.key)), const SizedBox(width: 7),
              ],
              PopupMenuButton<String>(
                tooltip: 'Filter by difficulty',
                onSelected: state.setDifficulty,
                itemBuilder: (_) => PlantsProvider.difficulties.entries.map((entry) =>
                  PopupMenuItem(value: entry.key, child: Text(entry.value))).toList(),
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: state.difficulty.isEmpty ? Colors.white : AppColors.brandTint,
                    borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.line)),
                  child: Row(children: [const Icon(Icons.tune, size: 15), const SizedBox(width: 5),
                    Text(state.difficulty.isEmpty ? 'Filter' : PlantsProvider.difficulties[state.difficulty]!,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800))])),
              ),
            ]),
          )),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Your collections', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontFamily: bodyFont, fontSize: 15, fontWeight: FontWeight.w900)),
            TextButton(onPressed: () => context.push('/encyclopedia/collections'),
              child: const Text('See all', style: TextStyle(color: AppColors.brand, fontWeight: FontWeight.w900))),
          ]),
          SizedBox(height: 72, child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _collectionsFuture, builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: LinearProgressIndicator());
              }
              if (snapshot.hasError) {
                return const Align(alignment: Alignment.centerLeft, child: Text(
                  'Could not load your collections. Pull down to try again.',
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 12)));
              }
              final collections = snapshot.data ?? [];
              if (collections.isEmpty) {
                return Align(alignment: Alignment.centerLeft, child: Text(
                  context.read<AuthProvider>().token == null ? 'Log in to view your collections' : 'No collections yet. Tap See all to create one.',
                  style: const TextStyle(color: AppColors.inkSoft, fontSize: 12)));
              }
              return ListView.separated(scrollDirection: Axis.horizontal, itemCount: collections.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8), itemBuilder: (context, index) {
                  final collection = collections[index];
                  final plants = (collection['plants'] as List? ?? []);
                  final first = plants.isEmpty ? null : Map<String, dynamic>.from(plants.first as Map);
                  final image = first?['thumb_image_url']?.toString() ?? '';
                  return InkWell(onTap: () => context.push('/encyclopedia/collections'), child: Container(
                    width: 142, padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: Colors.white,
                      borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
                    child: Row(children: [
                      ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 38, height: 42,
                        child: image.isEmpty ? Container(color: AppColors.brandTint, child: const Icon(Icons.spa, color: AppColors.brand))
                          : Image.network(_service.imageUrl(image), fit: BoxFit.cover))),
                      const SizedBox(width: 7), Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(collection['name']?.toString() ?? 'Collection', maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11)),
                          Text('${plants.length} plants', style: const TextStyle(fontSize: 9, color: AppColors.inkSoft)),
                        ])),
                    ]),
                  ));
                });
            },
          )),
          const SizedBox(height: 8),
          Consumer<PlantsProvider>(builder: (context, state, _) {
            if (state.loading) {
              return LayoutBuilder(builder: (context, constraints) {
                final columns = constraints.maxWidth >= 600 ? 3 : 2;
                final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
                return Wrap(spacing: 12, runSpacing: 12, children: [
                  for (var i = 0; i < columns * 2; i++) SizedBox(width: width, child: const PlantCardSkeleton()),
                ]);
              });
            }
            if (state.error != null) return _Notice(title: "Couldn't load plants", message: state.error.toString(), onRetry: state.load);
            if (state.plants.isEmpty) return const _Notice(title: 'No plants found', message: 'Try another search or filter.');
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Showing ${state.plants.length} plants', style: const TextStyle(fontSize: 11, color: AppColors.inkSoft)),
              const SizedBox(height: 10),
              LayoutBuilder(builder: (context, constraints) {
                final columns = constraints.maxWidth >= 600 ? 3 : 2;
                final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
                return Wrap(spacing: 12, runSpacing: 12, children: [
                  for (final Plant plant in state.plants)
                    SizedBox(width: width, child: PlantCard(plant: plant, service: _service,
                      onTap: () => context.push('/encyclopedia/plants/${plant.slug}'))),
                ]);
              }),
            ]);
          }),
        ],
      )),
    ),
  );
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.label, required this.selected, required this.onTap});
  final String label; final bool selected; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(onTap: onTap, borderRadius: BorderRadius.circular(24),
    child: Container(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(color: selected ? AppColors.brand : Colors.white, borderRadius: BorderRadius.circular(24),
        border: Border.all(color: selected ? AppColors.brand : AppColors.line)),
      child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: selected ? Colors.white : AppColors.ink))));
}

class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.message, this.onRetry});
  final String title; final String message; final Future<void> Function()? onRetry;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)),
    child: Column(children: [
      CircleAvatar(backgroundColor: AppColors.brandTint,
        child: Icon(onRetry == null ? Icons.search : Icons.cloud_off_outlined, color: AppColors.brand)),
      const SizedBox(height: 12),
      Text(title, textAlign: TextAlign.center, style: const TextStyle(fontFamily: titleFont, fontSize: 22, color: AppColors.ink)),
      const SizedBox(height: 6),
      Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.inkSoft)),
      if (onRetry != null) ...[
        const SizedBox(height: 16),
        FilledButton(onPressed: onRetry, style: FilledButton.styleFrom(backgroundColor: AppColors.brand), child: const Text('Try again')),
      ],
    ]),
  );
}
