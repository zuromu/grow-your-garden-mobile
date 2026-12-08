import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/plant_service.dart';
import '../theme/app_theme.dart';
import '../widgets/encyclopedia_login_sheet.dart';

class EncyclopediaPlantCollectionPage extends StatefulWidget {
  const EncyclopediaPlantCollectionPage({super.key});
  @override State<EncyclopediaPlantCollectionPage> createState() => _EncyclopediaPlantCollectionPageState();
}

class _EncyclopediaPlantCollectionPageState extends State<EncyclopediaPlantCollectionPage> {
  late PlantService _service;
  late Future<List<Map<String, dynamic>>> _future;
  @override void initState() { super.initState(); _refreshFuture(); }
  void _refreshFuture() {
    final token = context.read<AuthProvider>().token;
    _service = PlantService(token: token);
    _future = token == null ? Future.value(<Map<String, dynamic>>[]) : _service.getCollections();
  }
  Future<void> _reload() async { setState(_refreshFuture); await _future; }

  Future<void> _create() async {
    if (context.read<AuthProvider>().token == null) {
      final loggedIn = await ensureEncyclopediaLogin(context, 'create a collection');
      if (!loggedIn || !mounted) return;
      _refreshFuture();
    }
    final controller = TextEditingController();
    final name = await showDialog<String>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('New collection'), content: TextField(controller: controller, autofocus: true,
        decoration: const InputDecoration(hintText: 'Collection name')),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Create'))],
    ));
    controller.dispose();
    if (name == null || name.isEmpty) return;
    try { await _service.createCollection(name); await _reload(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> _delete(Map<String, dynamic> collection) async {
    final id = (collection['id'] as num).toInt();
    final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Delete collection?'), content: Text('Delete "${collection['name']}"?'),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete'))],
    ));
    if (confirmed != true) return;
    try { await _service.deleteCollection(id); await _reload(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.page,
    appBar: AppBar(backgroundColor: AppColors.page, title: const Text('Collections'), actions: [
      Padding(padding: const EdgeInsets.only(right: 12), child: FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: AppColors.brandSoft, foregroundColor: AppColors.ink),
        onPressed: _create, icon: const Icon(Icons.add), label: const Text('New'))),
    ]),
    body: RefreshIndicator(onRefresh: _reload, child: FutureBuilder<List<Map<String, dynamic>>>(future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) return ListView(children: [Padding(padding: const EdgeInsets.all(24), child: Text(snapshot.error.toString()))]);
        final collections = snapshot.data ?? [];
        if (collections.isEmpty) {
          return ListView(padding: const EdgeInsets.all(16), children: [
            const Text('Separate lists for different spaces, seasons or plans.\nOnly you can see them.', style: TextStyle(color: AppColors.inkSoft, fontSize: 12)),
            const SizedBox(height: 28),
            Center(child: Text(context.read<AuthProvider>().token == null
              ? 'Log in to view your private collections.'
              : 'No collections yet. Create your first one.')),
          ]);
        }
        return ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 24), children: [
          const Text('Separate lists for different spaces, seasons or plans.\nOnly you can see them.',
            style: TextStyle(color: AppColors.inkSoft, fontSize: 12, height: 1.35)),
          const SizedBox(height: 12),
          for (final collection in collections) _CollectionCard(collection: collection, service: _service, onDelete: () => _delete(collection)),
        ]);
      },
    )),
  );
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.collection, required this.service, required this.onDelete});
  final Map<String, dynamic> collection; final PlantService service; final VoidCallback onDelete;
  @override Widget build(BuildContext context) {
    final plants = (collection['plants'] as List? ?? []);
    final first = plants.isNotEmpty ? Map<String, dynamic>.from(plants.first as Map) : null;
    final second = plants.length > 1 ? Map<String, dynamic>.from(plants[1] as Map) : null;
    Widget thumb(Map<String, dynamic>? plant) {
      final path = plant?['thumb_image_url']?.toString() ?? '';
      return SizedBox(width: 40, height: 44, child: path.isEmpty ? Container(color: AppColors.brandTint,
        child: const Icon(Icons.spa, color: AppColors.brand)) : Image.network(service.imageUrl(path), fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(color: AppColors.brandTint, child: const Icon(Icons.spa, color: AppColors.brand))));
    }
    return Card(margin: const EdgeInsets.only(bottom: 10), color: Colors.white, child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      leading: SizedBox(width: 76, child: Row(children: [ClipRRect(borderRadius: BorderRadius.circular(10), child: thumb(first)),
        const SizedBox(width: 3), ClipRRect(borderRadius: BorderRadius.circular(10), child: thumb(second))])),
      title: Text(collection['name']?.toString() ?? 'Collection', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
      subtitle: Text('${plants.length} plants', style: const TextStyle(fontSize: 10, color: AppColors.inkSoft)),
      trailing: PopupMenuButton<String>(onSelected: (value) { if (value == 'delete') onDelete(); },
        itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Delete collection'))],
        icon: const Icon(Icons.more_horiz)),
    ));
  }
}
