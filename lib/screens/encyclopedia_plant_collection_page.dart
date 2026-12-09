import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/plant_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/circle_icon_button.dart';
import '../widgets/encyclopedia_login_sheet.dart';
import '../widgets/motion.dart';
import '../widgets/state_message.dart';

class EncyclopediaPlantCollectionPage extends StatefulWidget {
  const EncyclopediaPlantCollectionPage({super.key});
  @override
  State<EncyclopediaPlantCollectionPage> createState() => _EncyclopediaPlantCollectionPageState();
}

class _EncyclopediaPlantCollectionPageState extends State<EncyclopediaPlantCollectionPage> {
  late PlantService _service;
  late Future<List<Map<String, dynamic>>> _future;
  @override
  void initState() {
    super.initState();
    _refreshFuture();
  }

  void _refreshFuture() {
    final token = context.read<AuthProvider>().token;
    _service = PlantService(token: token);
    _future = token == null ? Future.value(<Map<String, dynamic>>[]) : _service.getCollections();
  }

  Future<void> _reload() async {
    setState(_refreshFuture);
    await _future;
  }

  Future<void> _create() async {
    if (context.read<AuthProvider>().token == null) {
      final loggedIn = await ensureEncyclopediaLogin(context, 'create a collection');
      if (!loggedIn || !mounted) return;
      _refreshFuture();
    }
    final controller = TextEditingController();
    // Figma 995:9370: a sheet with one field and a Create button
    final name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(sheetContext).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'New collection',
              style: TextStyle(fontFamily: titleFont, fontSize: 20, height: 26 / 20, color: AppColors.ink),
            ),
            const SizedBox(height: 16),
            AuthTextField(
              label: 'Name',
              controller: controller,
              hint: 'e.g. My Balcony',
              textInputAction: TextInputAction.done,
              onSubmitted: (value) {
                if (value.trim().isNotEmpty) Navigator.pop(sheetContext, value.trim());
              },
            ),
            const SizedBox(height: 16),
            // Create stays off until the collection has a name
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => FilledButton(
                onPressed: value.text.trim().isEmpty ? null : () => Navigator.pop(sheetContext, value.text.trim()),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                child: const Text('Create'),
              ),
            ),
          ],
        ),
      ),
    );
    // No dispose: the sheet is still animating out and using the field (see garden_page).
    if (name == null || name.isEmpty) return;
    try {
      await _service.createCollection(name);
      await _reload();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Collection "$name" created.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _delete(Map<String, dynamic> collection) async {
    final id = (collection['id'] as num).toInt();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete collection?'),
        content: Text('Delete "${collection['name']}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.deleteCollection(id);
      await _reload();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.page,
    appBar: AppBar(
      backgroundColor: AppColors.page,
      automaticallyImplyLeading: false,
      leadingWidth: 56,
      titleSpacing: 12,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: CircleIconButton(
          icon: Icons.chevron_left,
          tooltip: 'Back',
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      title: const Text(
        'Collections',
        style: TextStyle(fontFamily: bodyFont, fontSize: 17, fontWeight: FontWeight.w700),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brandSoft,
              foregroundColor: AppColors.brand,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            onPressed: _create,
            icon: const Icon(Icons.add, size: 24),
            label: const Text('New'),
          ),
        ),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: _reload,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.brand));
          }
          if (snapshot.hasError) {
            return ListView(
              children: [
                StateMessage(
                  error: true,
                  icon: Icons.cloud_off_outlined,
                  title: "Couldn't load your collections",
                  message: 'Check your connection and try again.',
                  buttonLabel: 'Try again',
                  onPressed: _reload,
                ),
              ],
            );
          }
          final collections = snapshot.data ?? [];
          final loggedIn = context.read<AuthProvider>().token != null;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
            children: [
              const Text(
                'Separate lists for different spaces, seasons or plans. Only you can see them.',
                style: TextStyle(color: AppColors.inkSoft, fontSize: 14, height: 20 / 14),
              ),
              const SizedBox(height: 16),
              if (collections.isEmpty)
                StateMessage(
                  big: true,
                  icon: Icons.bookmark_border,
                  title: loggedIn ? 'Start your first collection' : 'Log in to see your collections',
                  message: 'Make a list for a space or a season, then save plants into it from the guide.',
                  buttonLabel: 'New collection',
                  onPressed: _create,
                )
              else
                for (final collection in collections) ...[
                  Pressable(
                    child: _CollectionCard(
                      collection: collection,
                      service: _service,
                      onDelete: () => _delete(collection),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
            ],
          );
        },
      ),
    ),
  );
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.collection, required this.service, required this.onDelete});
  final Map<String, dynamic> collection;
  final PlantService service;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final plants = (collection['plants'] as List? ?? []);
    final first = plants.isNotEmpty ? Map<String, dynamic>.from(plants.first as Map) : null;
    final second = plants.length > 1 ? Map<String, dynamic>.from(plants[1] as Map) : null;
    Widget thumb(Map<String, dynamic>? plant, {bool front = false}) {
      final path = plant?['thumb_image_url']?.toString() ?? '';
      final empty = Container(
        color: AppColors.brandTint,
        child: const Icon(Icons.spa, color: AppColors.brand),
      );
      return Container(
        width: 56,
        height: 56,
        // Figma 995:9180: two photos overlap, the front one has a white edge
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: front ? Border.all(color: Colors.white, width: 2) : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(front ? 12 : 14),
          child: path.isEmpty
              ? empty
              : Image.network(service.imageUrl(path), fit: BoxFit.cover, errorBuilder: (_, _, _) => empty),
        ),
      );
    }

    final count = plants.length;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            SizedBox(
              width: 96,
              height: 56,
              child: Stack(
                children: [
                  thumb(first),
                  Positioned(left: 40, child: thumb(second, front: true)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    collection['name']?.toString() ?? 'Collection',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      height: 22 / 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    count == 1 ? '1 plant' : '$count plants',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkSoft),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'delete') onDelete();
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Delete collection'))],
              icon: const Icon(Icons.more_horiz, color: AppColors.ink),
            ),
          ],
        ),
      ),
    );
  }
}
