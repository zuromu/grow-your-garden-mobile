import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../models/plant.dart';
import '../providers/auth_provider.dart';
import '../providers/plants_provider.dart';
import '../services/plant_service.dart';
import '../theme/app_theme.dart';
import '../widgets/motion.dart';
import '../widgets/pill_chip.dart';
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

  void _openFilters(PlantsProvider state) => showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _FilterSheet(state: state),
  );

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
        actions: [Padding(padding: const EdgeInsets.only(right: 16), child: IconButton(
          tooltip: 'Your collections',
          onPressed: () => context.push('/encyclopedia/collections'),
          style: IconButton.styleFrom(backgroundColor: AppColors.brandSoft, fixedSize: const Size(40, 40)),
          icon: const Icon(Icons.bookmark_border, color: AppColors.ink, size: 24)))],
      ),
      body: RefreshIndicator(onRefresh: _refresh, child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          TextField(controller: _search, onChanged: _searchChanged,
            decoration: InputDecoration(hintText: 'Search plants, like "basil"', prefixIcon: const Icon(Icons.search),
              filled: true, fillColor: AppColors.brandTint, contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none))),
          const SizedBox(height: 12),
          Consumer<PlantsProvider>(builder: (context, state, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              FadingRow(children: [
                _FiltersButton(count: state.activeCount, onTap: () => _openFilters(state)),
                for (final entry in PlantsProvider.categories.entries)
                  PillChip(label: entry.value, selected: state.category == entry.key,
                    onTap: () => state.setCategory(entry.key)),
              ]),
              AnimatedSize(duration: const Duration(milliseconds: 200), curve: Curves.easeOut,
                child: state.activeCount == 0 ? const SizedBox(width: double.infinity)
                  : Padding(padding: const EdgeInsets.only(top: 12), child: _AppliedBar(state: state))),
            ],
          )),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Your collections', style: Theme.of(context).textTheme.titleMedium),
            TextButton(onPressed: () => context.push('/encyclopedia/collections'),
              child: const Text('See all', style: TextStyle(color: AppColors.brand, fontSize: 14, fontWeight: FontWeight.w700))),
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
                final guest = context.read<AuthProvider>().token == null;
                // A small card instead of a lonely line of text
                return Material(color: Colors.white, borderRadius: BorderRadius.circular(16),
                  child: InkWell(borderRadius: BorderRadius.circular(16),
                    onTap: () => guest ? context.push('/login') : context.push('/encyclopedia/collections'),
                    child: Container(padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
                      child: Row(children: [
                        Container(width: 40, height: 40, decoration: BoxDecoration(color: AppColors.brandTint, borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.bookmark_add_outlined, color: AppColors.brand)),
                        const SizedBox(width: 12),
                        Expanded(child: Text(guest ? 'Log in to save plants into collections' : 'No collections yet. Make your first one.',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink))),
                        const Icon(Icons.chevron_right, color: AppColors.inkSoft),
                      ]))));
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
                final width = (constraints.maxWidth - (columns - 1) * 16) / columns;
                return Wrap(spacing: 16, runSpacing: 16, children: [
                  for (var i = 0; i < columns * 2; i++) SizedBox(width: width, child: const PlantCardSkeleton()),
                ]);
              });
            }
            if (state.error != null) return _Notice(title: "Couldn't load plants", message: state.error.toString(), onRetry: state.load);
            if (state.plants.isEmpty) {
              return state.activeCount == 0
                ? const _Notice(title: 'No plants found', message: 'Try another name.')
                : _Notice(title: 'No plants found', message: 'Try another name, or remove the ${_filterNames(state).join(', ')} filter.',
                    actionLabel: 'Clear filters', onAction: () async => state.clearFilters());
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Showing ${state.plants.length} plants', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
              const SizedBox(height: 16),
              LayoutBuilder(builder: (context, constraints) {
                final columns = constraints.maxWidth >= 600 ? 3 : 2;
                final width = (constraints.maxWidth - (columns - 1) * 16) / columns;
                return Wrap(spacing: 16, runSpacing: 16, children: [
                  for (final (i, Plant plant) in state.plants.indexed)
                    SizedBox(width: width, child: EnterUp(key: ValueKey(plant.slug), index: i, child: Pressable(
                      child: PlantCard(plant: plant, service: _service,
                        onTap: () => context.push('/encyclopedia/plants/${plant.slug}'))))),
                ]);
              }),
            ]);
          }),
        ],
      )),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.message, this.onRetry, this.onAction, this.actionLabel});
  final String title; final String message; final Future<void> Function()? onRetry;
  final Future<void> Function()? onAction; final String? actionLabel;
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
      if (onRetry != null || onAction != null) ...[
        const SizedBox(height: 16),
        FilledButton(onPressed: onRetry ?? onAction, style: FilledButton.styleFrom(backgroundColor: AppColors.brand),
          child: Text(onRetry != null ? 'Try again' : actionLabel!)),
      ],
    ]),
  );
}

List<String> _filterNames(PlantsProvider state) => [
  if (state.category != 'all') PlantsProvider.categories[state.category]!,
  for (final level in state.levels) PlantsProvider.difficulties[level]!,
];

/// "Filters" button with a count badge once something is filtered.
class _FiltersButton extends StatelessWidget {
  const _FiltersButton({required this.count, required this.onTap});
  final int count; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: count == 0 ? Colors.white : AppColors.brandTint,
    shape: StadiumBorder(side: BorderSide(color: count == 0 ? AppColors.line : AppColors.brand)),
    child: InkWell(onTap: onTap, customBorder: const StadiumBorder(), child: Container(
      height: 36, padding: const EdgeInsets.fromLTRB(12, 0, 14, 0),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.tune, size: 18, color: AppColors.ink),
        const SizedBox(width: 6),
        const Text('Filters', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
        // The badge pops in a beat after the button changes colour
        AnimatedSize(duration: const Duration(milliseconds: 200), curve: Curves.easeOut, child: count == 0
          ? const SizedBox.shrink()
          : Padding(padding: const EdgeInsets.only(left: 6), child: TweenAnimationBuilder<double>(
              key: ValueKey(count), tween: Tween(begin: 0.6, end: 1), curve: Curves.easeOutBack,
              duration: const Duration(milliseconds: 250),
              builder: (context, v, child) => Transform.scale(scale: v, child: child),
              child: Container(width: 20, height: 20, alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.brand, shape: BoxShape.circle),
                child: Text('$count', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white))))),
        ),
      ]),
    )),
  );
}

/// One removable chip per active filter, plus "Clear all".
class _AppliedBar extends StatelessWidget {
  const _AppliedBar({required this.state});
  final PlantsProvider state;
  @override
  Widget build(BuildContext context) => SizedBox(height: 32, child: Row(children: [
    Expanded(child: ListView(scrollDirection: Axis.horizontal, children: [
      if (state.category != 'all')
        _AppliedChip(label: PlantsProvider.categories[state.category]!, onRemove: () => state.setCategory('all')),
      for (final level in state.levels)
        _AppliedChip(label: PlantsProvider.difficulties[level]!, onRemove: () => state.removeLevel(level)),
    ])),
    TextButton(onPressed: state.clearFilters,
      child: const Text('Clear all', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.brand))),
  ]));
}

class _AppliedChip extends StatelessWidget {
  const _AppliedChip({required this.label, required this.onRemove});
  final String label; final VoidCallback onRemove;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(right: 8), child: Material(
    color: AppColors.brandTint, shape: const StadiumBorder(),
    child: InkWell(onTap: onRemove, customBorder: const StadiumBorder(), child: Container(
      height: 32, padding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
        const SizedBox(width: 6),
        Icon(Icons.close, size: 16, color: AppColors.ink, semanticLabel: 'Remove $label filter'),
      ]),
    )),
  ));
}

/// Bottom sheet: category (pick one) and care level (pick any).
/// Changes apply only on "Show N plants"; closing the sheet discards them.
class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.state});
  final PlantsProvider state;
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _category = widget.state.category;
  late Set<String> _levels = {...widget.state.levels};

  Widget _group(String title, String hint, List<Widget> chips) => Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink))),
        Text(hint, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
      ]),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: chips),
    ]);

  @override
  Widget build(BuildContext context) {
    final count = widget.state.matching(_category, _levels).length;
    return SafeArea(child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 36, height: 4,
          decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 20),
        const Text('Filters', style: TextStyle(fontFamily: titleFont, fontSize: 24, color: AppColors.ink)),
        const SizedBox(height: 20),
        _group('Category', 'Pick one', [
          for (final entry in PlantsProvider.categories.entries)
            PillChip(label: entry.value, selected: _category == entry.key,
              onTap: () => setState(() => _category = entry.key)),
        ]),
        const SizedBox(height: 20),
        _group('Care level', 'Pick any', [
          for (final entry in PlantsProvider.difficulties.entries)
            PillChip(label: entry.value, check: true, selected: _levels.contains(entry.key),
              onTap: () => setState(() => _levels.contains(entry.key) ? _levels.remove(entry.key) : _levels.add(entry.key))),
        ]),
        const SizedBox(height: 20),
        Row(children: [
          SizedBox(height: 52, child: TextButton(
            onPressed: () => setState(() { _category = 'all'; _levels = {}; }),
            style: TextButton.styleFrom(shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: 20)),
            child: const Text('Clear all', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.brand)))),
          const SizedBox(width: 12),
          Expanded(child: SizedBox(height: 52, child: FilledButton(
            onPressed: () { widget.state.apply(_category, _levels); Navigator.pop(context); },
            style: FilledButton.styleFrom(backgroundColor: AppColors.brand, shape: const StadiumBorder()),
            child: Text('Show $count ${count == 1 ? 'plant' : 'plants'}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))))),
        ]),
      ]),
    ));
  }
}
