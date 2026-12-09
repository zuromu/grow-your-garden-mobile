import 'package:go_router/go_router.dart';
import '../router/routes.dart';
import 'package:material_ui/material_ui.dart';
import '../widgets/motion.dart';
import 'package:provider/provider.dart';

import '../models/event.dart';
import '../models/plant.dart';
import '../providers/auth_provider.dart';
import '../services/event_service.dart';
import '../services/garden_service.dart';
import '../services/plant_service.dart';
import '../theme/app_theme.dart';
import '../widgets/encyclopedia_login_sheet.dart';
import '../widgets/event_card.dart' show DateBadge, eventTimeRange;
import 'event_detail_page.dart';

class EncyclopediaPlantDetailPage extends StatefulWidget {
  const EncyclopediaPlantDetailPage({super.key, required this.slug});
  final String slug;
  @override
  State<EncyclopediaPlantDetailPage> createState() => _EncyclopediaPlantDetailPageState();
}

class _EncyclopediaPlantDetailPageState extends State<EncyclopediaPlantDetailPage> {
  late final PlantService _service;
  late Future<Plant> _plant;
  @override
  void initState() {
    super.initState();
    _service = PlantService(token: context.read<AuthProvider>().token);
    _plant = _service.getPlant(widget.slug);
    final token = context.read<AuthProvider>().token;
    // Other modules' data about this plant, loaded next to the plant itself
    _events = _plant.then((plant) => EventService(token: token).getEvents(query: plant.name));
    _posts = GardenService(token: token).getPosts('all', plant: widget.slug);
  }

  late final Future<List<Event>> _events;
  late final Future<List<Map<String, dynamic>>> _posts;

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
    // White, so the sheet runs to the bottom of the screen on short pages
    backgroundColor: Colors.white,
    body: FutureBuilder<Plant>(future: _plant, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const _DetailSkeleton();
      if (snapshot.hasError || !snapshot.hasData) {
        return _DetailError(
          message: snapshot.error?.toString() ?? 'This plant is not in the encyclopedia.',
          onRetry: () => setState(() => _plant = _service.getPlant(widget.slug)),
        );
      }
      final plant = snapshot.data!;
      final image = _service.imageUrl(plant.cardImageUrl.isNotEmpty ? plant.cardImageUrl : plant.imageUrl);
      return CustomScrollView(slivers: [
        SliverToBoxAdapter(child: SizedBox(height: 330, child: Stack(fit: StackFit.expand, children: [
          Hero(tag: 'plant-photo-${plant.slug}', child: image.isEmpty
            ? Container(color: AppColors.brandTint, child: const Icon(Icons.spa, size: 60, color: AppColors.brand))
            : Image.network(image, fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) => progress == null ? child : Container(color: AppColors.brandTint),
                errorBuilder: (_, _, _) => Container(color: AppColors.brandTint, child: const Icon(Icons.spa, size: 60, color: AppColors.brand)))),
          // A soft light fade at the top so the phone's clock stays readable over the photo
          const Positioned(left: 0, right: 0, top: 0, height: 110, child: IgnorePointer(child: DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0x99FFFFFF), Color(0x00FFFFFF)]))))),
          // The white sheet's rounded top, drawn over the photo's bottom edge
          Positioned(left: 0, right: 0, bottom: 0, child: Container(height: 26,
            decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(26))))),
          Positioned(left: 16, top: MediaQuery.paddingOf(context).top + 8, child: _CircleButton(icon: Icons.arrow_back, onTap: () => Navigator.pop(context))),
          Positioned(right: 16, top: MediaQuery.paddingOf(context).top + 8, child: _CircleButton(icon: Icons.share_outlined,
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Plant sharing is coming soon.')))),)
        ]))),
        SliverToBoxAdapter(child: Container(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          color: Colors.white,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, children: [
              _Tag(plant.categoryLabel, AppColors.brandTint, text: AppColors.brand),
              if (plant.difficulty.isNotEmpty) _Tag(_cap(plant.difficulty), switch (plant.difficulty) {
                'easy' => AppColors.brandTint, 'hard' => const Color(0xFFFFB8B9), _ => const Color(0xFFF5E5A8),
              }, text: plant.difficulty == 'easy' ? AppColors.brand : AppColors.ink),
            ]),
            const SizedBox(height: 12),
            Text(plant.name, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 2),
            Text(plant.scientificName, style: const TextStyle(color: AppColors.inkSoft, fontSize: 14, fontStyle: FontStyle.italic)),
            const SizedBox(height: 16),
            Text(plant.description.isEmpty ? 'Learn how to care for ${plant.name} in your garden.' : plant.description,
              style: const TextStyle(color: AppColors.inkSoft, height: 1.5, fontSize: 16)),
            const SizedBox(height: 18),
            GridView(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2,
                mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 96), children: [
                _CareTile(icon: Icons.wb_sunny_outlined, title: 'SUNLIGHT', value: _cap(plant.sunlight.replaceAll('_', ' '))),
                _CareTile(icon: Icons.water_drop_outlined, title: 'WATERING', value: plant.wateringEvery.isNotEmpty ? 'Every ${plant.wateringEvery}' : _cap(plant.watering)),
                _CareTile(icon: Icons.eco_outlined, title: 'CARE LEVEL', value: _cap(plant.difficulty)),
                _CareTile(icon: Icons.calendar_month_outlined, title: 'CYCLE', value: _cap(plant.cycle)),
              ]),
            const SizedBox(height: 18),
            SizedBox(width: double.infinity, child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.brand, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15)),
              onPressed: () => _save(plant), child: const Text('Save to collection', style: TextStyle(fontWeight: FontWeight.w900)))),
            const SizedBox(height: 8),
            _Section(title: 'Growing guide', initiallyExpanded: true, children: [
              for (final tip in _guide(plant)) _GuideLine(tip),
              if (plant.careEstimated)
                const Padding(padding: EdgeInsets.only(top: 4), child: Text(
                  'Some care values are estimates. Check the soil and adjust for your spot and weather.',
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 12))),
            ]),
            _RelatedEvents(future: _events, plantName: plant.name),
            _GardenPosts(future: _posts),
            if (plant.imageCredit.isNotEmpty) Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text('${plant.imageCredit}. Plant info from ${plant.infoSource.isEmpty ? 'our plant database' : plant.infoSource}.',
                style: const TextStyle(color: AppColors.inkSoft, fontSize: 11)),
            ),
          ]),
        )),
      ]);
    }),
  );
}

String _cap(String value) => value.isEmpty ? 'Varies' : value.split(' ').map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap}); final IconData icon; final VoidCallback onTap;
  @override Widget build(BuildContext context) => Material(color: Colors.white, shape: const CircleBorder(), child: IconButton(onPressed: onTap, icon: Icon(icon, color: AppColors.ink)));
}
class _Tag extends StatelessWidget {
  const _Tag(this.label, this.color, {this.text = AppColors.ink}); final String label; final Color color; final Color text;
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
    child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: text)));
}
class _CareTile extends StatelessWidget {
  const _CareTile({required this.icon, required this.title, required this.value}); final IconData icon; final String title; final String value;
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(
    color: AppColors.brandTint, borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: AppColors.ink, size: 24), const SizedBox(height: 4),
        Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.inkSoft)),
        const SizedBox(height: 2), Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
      ]));
}


/// Care tips written from the plant's sunlight, watering and cycle values.
List<String> _guide(Plant plant) {
  final light = switch (plant.sunlight) {
    'full_sun' => 'Light: 6+ hours of direct sun. A south or west facing balcony works best.',
    'full_sun_part_shade' => 'Light: full sun to light shade. Morning sun with some afternoon shade is ideal.',
    'part_shade' => 'Light: bright but indirect. Keep it out of harsh afternoon sun.',
    _ => 'Light: a bright spot near a window.',
  };
  final water = switch (plant.watering) {
    'frequent' => 'Water: keep the soil slightly moist. Check it every day in hot weather.',
    'minimum' => 'Water: let the soil dry out between waterings. Too much water rots the roots.',
    _ => 'Water: when the top 2 cm of soil feels dry, water deeply.',
  };
  final every = plant.wateringEvery.isEmpty ? '' : ' Usually every ${plant.wateringEvery}.';
  final cycle = switch (plant.cycle) {
    'annual' => 'Cycle: grows for one season. Save seeds or sow again next year.',
    'biennial' => 'Cycle: lives two years and usually flowers in the second.',
    'perennial' => 'Cycle: comes back every year with a little care.',
    _ => '',
  };
  return [light, '$water$every', if (cycle.isNotEmpty) cycle];
}

/// A card section that opens and closes, like the accordions in Figma.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.count, this.initiallyExpanded = false});
  final String title;
  final int? count;
  final bool initiallyExpanded;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Theme(
    // No divider lines from ExpansionTile
    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
    child: ExpansionTile(
      initiallyExpanded: initiallyExpanded,
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      shape: const Border(bottom: BorderSide(color: AppColors.line)),
      collapsedShape: const Border(bottom: BorderSide(color: AppColors.line)),
      title: Text(count == null ? title : '$title · $count',
        style: const TextStyle(fontFamily: titleFont, fontSize: 20, color: AppColors.ink)),
      children: children,
    ),
  );
}

class _GuideLine extends StatelessWidget {
  const _GuideLine(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.brandTint, borderRadius: BorderRadius.circular(16)),
    child: Text(text, style: const TextStyle(color: AppColors.ink, height: 1.4, fontSize: 14)),
  );
}

/// Upcoming Plant Events whose name or theme plant matches this plant.
class _RelatedEvents extends StatelessWidget {
  const _RelatedEvents({required this.future, required this.plantName});
  final Future<List<Event>> future;
  final String plantName;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Event>>(
    future: future,
    builder: (context, snapshot) {
      final events = snapshot.data ?? [];
      return _Section(
        title: 'Events growing $plantName',
        count: snapshot.hasData ? events.length : null,
        children: [
          if (snapshot.connectionState == ConnectionState.waiting)
            const LinearProgressIndicator()
          else if (snapshot.hasError)
            const Text("Couldn't load events right now.", style: TextStyle(color: AppColors.inkSoft))
          else if (events.isEmpty)
            Text('No upcoming events for $plantName yet. Host one from the Events tab.',
              style: const TextStyle(color: AppColors.inkSoft))
          else
            for (final event in events.take(3))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: DateBadge(date: event.startTime),
                title: Text(event.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${eventTimeRange(event)} · ${event.location}', maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right),
                // Pass the login, so RSVP works without asking to log in again
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => EventDetailPage(eventId: event.id!,
                    service: EventService(token: context.read<AuthProvider>().token)))),
              ),
        ],
      );
    },
  );
}

/// Garden posts tagged with this plant.
class _GardenPosts extends StatelessWidget {
  const _GardenPosts({required this.future});
  final Future<List<Map<String, dynamic>>> future;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: future,
    builder: (context, snapshot) {
      final posts = snapshot.data ?? [];
      return _Section(
        title: 'From the garden',
        count: snapshot.hasData ? posts.length : null,
        children: [
          if (snapshot.connectionState == ConnectionState.waiting)
            const LinearProgressIndicator()
          else if (snapshot.hasError)
            const Text("Couldn't load garden posts right now.", style: TextStyle(color: AppColors.inkSoft))
          else if (posts.isEmpty)
            const Text('Nobody has posted about this plant yet. Share yours in the Garden tab.',
              style: TextStyle(color: AppColors.inkSoft))
          else
            for (final post in posts.take(3))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.brandSoft,
                  // isEmpty check: an empty author_name would crash .first
                  child: Text(_firstLetter(post['author_name'] ?? post['username']),
                    style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800)),
                ),
                title: Text(post['caption']?.toString() ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text('@${post['username'] ?? ''} · ${post['like_count'] ?? 0} likes'),
                // Tapping a post's row opens the person who posted it
                onTap: (post['username'] ?? '').toString().isEmpty ? null
                    : () => context.push(AppRoutes.profile(post['username'].toString())),
              ),
        ],
      );
    },
  );
}

/// Grey blocks in the shape of the page while the plant loads.
class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();
  @override
  Widget build(BuildContext context) {
    Widget block(double height, {double? width}) => Container(
      height: height, width: width, margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: AppColors.brandTint, borderRadius: BorderRadius.circular(14)));
    return Shimmer(child: ListView(physics: const NeverScrollableScrollPhysics(), children: [
      Container(height: 330, color: AppColors.brandTint),
      Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        block(24, width: 120), block(36, width: 220), block(14), block(14), block(14, width: 200),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: block(90)), const SizedBox(width: 12), Expanded(child: block(90))]),
      ])),
    ]));
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => SafeArea(child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back)),
      const Spacer(),
      const Center(child: CircleAvatar(radius: 28, backgroundColor: AppColors.brandTint,
        child: Icon(Icons.spa_outlined, color: AppColors.brand))),
      const SizedBox(height: 12),
      const Center(child: Text("Couldn't load this plant",
        style: TextStyle(fontFamily: titleFont, fontSize: 22, color: AppColors.ink))),
      const SizedBox(height: 6),
      Center(child: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.inkSoft))),
      const SizedBox(height: 16),
      Center(child: FilledButton(onPressed: onRetry,
        style: FilledButton.styleFrom(backgroundColor: AppColors.brand), child: const Text('Try again'))),
      const Spacer(flex: 2),
    ]),
  ));
}

String _firstLetter(Object? name) {
  final text = name?.toString().trim() ?? '';
  return text.isEmpty ? '?' : text.characters.first.toUpperCase();
}
