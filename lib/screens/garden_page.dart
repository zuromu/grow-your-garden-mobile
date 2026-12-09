import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';

import '../router/routes.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/garden_service.dart';
import '../theme/app_theme.dart';
import '../widgets/motion.dart';
import '../widgets/event_card.dart' show PlantTag;
import '../widgets/pill_chip.dart';

const _filterNames = {
  'all': 'All',
  'vegetables': 'Vegetables',
  'herbs': 'Herbs',
  'flowers': 'Flowers',
  'comments': 'Popular',
  'mine': 'My posts',
};

class GardenPage extends StatefulWidget {
  const GardenPage({super.key});
  @override
  State<GardenPage> createState() => _GardenPageState();
}

class _GardenPageState extends State<GardenPage> {
  String _filter = 'all';
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _posts = [];
  Map<String, dynamic> _overview = {};

  GardenService get _api =>
      GardenService(token: context.read<AuthProvider>().token);
  bool get _loggedIn => context.read<AuthProvider>().isLoggedIn;

  String? _token;
  bool _started = false;

  // Load on start, and again whenever the user logs in or out (the tab stays alive)
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthProvider>().token;
    if (!_started || token != _token) {
      final reload = _started;
      _started = true;
      _token = token;
      if (reload && token == null && _filter == 'mine') _filter = 'all';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refresh();
      });
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        _api.getPosts(_filter),
        _api.getOverview(),
      ]);
      if (!mounted) return;
      setState(() {
        _posts = results[0] as List<Map<String, dynamic>>;
        _overview = results[1] as Map<String, dynamic>;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _filterTo(String filter) async {
    setState(() => _filter = filter);
    await _refresh();
  }

  void _requireLogin(String action, VoidCallback continuation) {
    if (!_loggedIn) {
      _loginSheet(action);
    } else {
      continuation();
    }
  }

  void _loginSheet(String action) {
    final username = TextEditingController();
    final password = TextEditingController();
    bool busy = false;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, update) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.spa_outlined, color: AppColors.brand, size: 35),
              const SizedBox(height: 10),
              Text(
                'Log in to $action',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: username,
                decoration: const InputDecoration(labelText: 'Username'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        update(() => busy = true);
                        try {
                          await sheetContext.read<AuthProvider>().login(
                            username.text.trim(),
                            password.text,
                          );
                          if (sheetContext.mounted) Navigator.pop(sheetContext);
                          await _refresh();
                        } catch (e) {
                          _message(e.toString());
                          update(() => busy = false);
                        }
                      },
                child: Text(busy ? 'Logging in...' : 'Log in'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Not now'),
              ),
            ],
          ),
        ),
      ),
    );
    // No dispose here: the sheet is still animating out and using its fields
    // (disposing early gave a red '_dependents.isEmpty' screen). They are freed with the sheet.
  }

  Future<void> _openComposer([Map<String, dynamic>? existing]) async {
    final caption = TextEditingController(
      text: existing?['caption']?.toString() ?? '',
    );
    List<Map<String, dynamic>> plants = [];
    try {
      plants = await _api.getPlants();
    } catch (e) {
      _message(e.toString());
    }
    if (!mounted) {
      caption.dispose();
      return;
    }
    String plantId = '';
    final oldSlug = existing?['plant_slug']?.toString();
    for (final p in plants) {
      if (p['slug'] == oldSlug) plantId = p['id'].toString();
    }
    Uint8List? bytes;
    String? filename;
    bool removePhoto = false;
    bool busy = false;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (pageContext) => StatefulBuilder(
          builder: (context, update) => Scaffold(
            backgroundColor: AppColors.page,
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: busy ? null : () => Navigator.pop(pageContext),
              ),
              title: Text(existing == null ? 'New post' : 'Edit post'),
              actions: [
                TextButton(
                  onPressed: busy
                      ? null
                      : () async {
                          if (caption.text.trim().isEmpty) {
                            _message('Please write a caption.');
                            return;
                          }
                          update(() => busy = true);
                          try {
                            await _api.savePost(
                              id: existing?['id']?.toString(),
                              caption: caption.text.trim(),
                              plantId: plantId,
                              photoBytes: bytes,
                              photoName: filename,
                              removePhoto: removePhoto,
                            );
                            if (pageContext.mounted) Navigator.pop(pageContext);
                            await _refresh();
                            _message(
                              existing == null
                                  ? 'Post shared!'
                                  : 'Post updated!',
                            );
                          } catch (e) {
                            _message(e.toString());
                            update(() => busy = false);
                          }
                        },
                  child: Text(busy ? 'Saving...' : 'Post'),
                ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                InkWell(
                  onTap: busy
                      ? null
                      : () async {
                          final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1440,
                            imageQuality: 80,
                          );
                          if (picked == null) return;
                          final data = await picked.readAsBytes();
                          if (data.length > 2 * 1024 * 1024) {
                            _message('Choose a photo smaller than 2 MB.');
                            return;
                          }
                          update(() {
                            bytes = data;
                            filename = picked.name;
                            removePhoto = false;
                          });
                        },
                  child: Container(
                    height: 235,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.brandTint,
                      border: Border.all(
                        color: AppColors.brand,
                        style: BorderStyle.solid,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: bytes != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(bytes!, fit: BoxFit.cover),
                              ),
                              Positioned(
                                right: 6,
                                top: 6,
                                child: IconButton.filled(
                                  onPressed: () => update(() => bytes = null),
                                  icon: const Icon(Icons.close),
                                ),
                              ),
                            ],
                          )
                        : (existing?['photo_url']?.toString().isNotEmpty ==
                                  true &&
                              !removePhoto)
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  existing!['photo_url'].toString(),
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                right: 6,
                                top: 6,
                                child: IconButton.filled(
                                  onPressed: () =>
                                      update(() => removePhoto = true),
                                  icon: const Icon(Icons.close),
                                ),
                              ),
                            ],
                          )
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                color: AppColors.brand,
                                size: 38,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Add a photo',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'JPG, PNG or WebP • max 2 MB',
                                style: TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: caption,
                  maxLength: 1000,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Caption',
                    hintText: "Share what's growing in your garden...",
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  // The dropdown would use the big serif title style by default
                  style: const TextStyle(
                    fontFamily: bodyFont,
                    fontSize: 16,
                    color: AppColors.ink,
                  ),
                  initialValue: plantId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Plant'),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('No plant tag'),
                    ),
                    ...plants.map(
                      (p) => DropdownMenuItem(
                        value: p['id'].toString(),
                        child: Text(p['name'].toString()),
                      ),
                    ),
                  ],
                  onChanged: (value) => update(() => plantId = value ?? ''),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // No dispose here: the sheet is still animating out and using its fields
    // (disposing early gave a red '_dependents.isEmpty' screen). They are freed with the sheet.
  }

  Future<void> _like(Map<String, dynamic> post) async {
    _requireLogin('like posts', () async {
      final wanted = post['is_liked'] != true;
      if (wanted) HapticFeedback.lightImpact();
      try {
        final data = await _api.setLike(post['id'].toString(), wanted);
        if (mounted) {
          setState(() {
            post['is_liked'] = data['liked'];
            post['like_count'] = data['like_count'];
          });
        }
      } catch (e) {
        _message(e.toString());
      }
    });
  }

  Future<void> _postOptions(Map<String, dynamic> post) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (post['can_edit'] == true)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit post'),
                onTap: () {
                  Navigator.pop(context);
                  _openComposer(post);
                },
              ),
            if (post['can_delete'] == true)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.danger,
                ),
                title: const Text('Delete post'),
                onTap: () async {
                  Navigator.pop(context);
                  final confirm = await showDialog<bool>(
                    context: this.context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete this post?'),
                      content: const Text('This cannot be undone.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.danger,
                          ),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    try {
                      await _api.deletePost(post['id'].toString());
                      await _refresh();
                    } catch (e) {
                      _message(e.toString());
                    }
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _comments(Map<String, dynamic> post) async {
    final input = TextEditingController();
    List<Map<String, dynamic>> comments = [];
    bool loading = true;
    String? error;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (ctx, update) {
          Future<void> reload() async {
            try {
              final result = await _api.getComments(post['id'].toString());
              if (sheetContext.mounted) {
                update(() {
                  comments = result;
                  loading = false;
                  error = null;
                });
              }
            } catch (e) {
              if (sheetContext.mounted) {
                update(() {
                  error = e.toString();
                  loading = false;
                });
              }
            }
          }

          if (loading && comments.isEmpty && error == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) => reload());
          }
          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              16 + MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: SizedBox(
              height: MediaQuery.sizeOf(ctx).height * .65,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Comments',
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const Divider(),
                  Expanded(
                    child: loading
                        ? const Center(child: CircularProgressIndicator())
                        : error != null
                        ? Center(child: Text(error!))
                        : comments.isEmpty
                        ? const Center(
                            child: Text('No comments yet. Be the first!'),
                          )
                        : ListView.builder(
                            itemCount: comments.length,
                            itemBuilder: (ctx, i) {
                              final comment = comments[i];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const CircleAvatar(
                                  child: Icon(Icons.person_outline),
                                ),
                                title: Text(
                                  '${comment['author_name']}  ·  ${comment['age']}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  comment['text']?.toString() ?? '',
                                ),
                                trailing: comment['can_delete'] == true
                                    ? IconButton(
                                        icon: const Icon(Icons.delete_outline),
                                        onPressed: () async {
                                          try {
                                            await _api.deleteComment(
                                              comment['id'] as int,
                                            );
                                            await reload();
                                            await _refresh();
                                          } catch (e) {
                                            _message(e.toString());
                                          }
                                        },
                                      )
                                    : null,
                              );
                            },
                          ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: input,
                          maxLength: 1000,
                          decoration: const InputDecoration(
                            hintText: 'Add a comment...',
                            counterText: '',
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          if (input.text.trim().isEmpty) return;
                          if (!_loggedIn) {
                            Navigator.pop(ctx);
                            _loginSheet('comment');
                            return;
                          }
                          try {
                            await _api.addComment(
                              post['id'].toString(),
                              input.text.trim(),
                            );
                            input.clear();
                            await reload();
                            await _refresh();
                          } catch (e) {
                            _message(e.toString());
                          }
                        },
                        child: const Text('Post'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    // No dispose here: the sheet is still animating out and using its fields
    // (disposing early gave a red '_dependents.isEmpty' screen). They are freed with the sheet.
  }

  Widget _image(String url, {double? height, double radius = 14}) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    // PWS sends photo links as http://, which phones and browsers block, so ask for https://
    child: ColoredBox(
      color: AppColors.brandTint,
      child: Image.network(
        url.startsWith('http://')
            ? url.replaceFirst('http://', 'https://')
            : url,
        width: double.infinity,
        height: height,
        fit: BoxFit.cover,
        // A soft green box while the photo downloads, then the photo fades in
        frameBuilder: (context, child, frame, loadedSync) => loadedSync
            ? child
            : AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                child: child,
              ),
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : Container(height: height ?? 180, color: AppColors.brandTint),
        errorBuilder: (_, _, _) => Container(
          height: height ?? 180,
          color: AppColors.brandTint,
          child: const Icon(
            Icons.local_florist_outlined,
            color: AppColors.brand,
          ),
        ),
      ),
    ),
  );

  Widget _postCard(Map<String, dynamic> post, {bool openOnTap = true}) => Card(
    margin: const EdgeInsets.only(bottom: 16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      // null disables the tap (and the ink splash) on the detail screen
      onTap: openOnTap ? () => _openPost(post) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            // Tapping the gardener opens their profile
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                final username = (post['username'] ?? '').toString();
                if (username.isNotEmpty) {
                  context.push(AppRoutes.profile(username));
                }
              },
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: _avatarColor(post['username']),
                    child: Text(
                      _initials(post['author_name'] ?? post['username']),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post['author_name']?.toString() ?? 'Gardener',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '@${post['username'] ?? ''} · ${post['age'] ?? ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (post['can_edit'] == true || post['can_delete'] == true)
                    IconButton(
                      onPressed: () => _postOptions(post),
                      icon: const Icon(Icons.more_horiz),
                    ),
                ],
              ),
            ),
          ),
          if ((post['photo_url'] ?? '').toString().isNotEmpty)
            DoubleTapHeart(
              // Double tap likes (never unlikes), like on Instagram
              onDoubleTap: () {
                if (post['is_liked'] != true) _like(post);
              },
              child: _image(
                post['photo_url'].toString(),
                height: 420,
                radius: 0,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _like(post),
                      tooltip: post['is_liked'] == true ? 'Unlike' : 'Like',
                      // The heart pops when it changes
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(
                              scale: CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutBack,
                              ),
                              child: child,
                            ),
                        child: Icon(
                          post['is_liked'] == true
                              ? Icons.favorite
                              : Icons.favorite_border,
                          key: ValueKey(post['is_liked'] == true),
                          color: post['is_liked'] == true
                              ? AppColors.danger
                              : AppColors.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _comments(post),
                      tooltip: 'Comments',
                      icon: const Icon(Icons.chat_bubble_outline),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _plural(post['like_count'], 'like'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  '${post['author_name'] ?? post['username'] ?? 'Gardener'}  ',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(text: post['caption']?.toString() ?? ''),
                          ],
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.ink,
                        ),
                      ),
                      if ((post['plant_name'] ?? '').toString().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: PlantTag(name: post['plant_name'].toString()),
                        ),
                      if ((post['comment_count'] ?? 0) as num > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          post['comment_count'] == 1
                              ? 'View 1 comment'
                              : 'View all ${post['comment_count']} comments',
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  void _openPost(Map<String, dynamic> post) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (ctx) => Scaffold(
          appBar: AppBar(title: const Text('Post')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _postCard(post, openOnTap: false),
              FilledButton(
                onPressed: () => _comments(post),
                child: const Text('View comments'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _featureCard(Widget child) => Card(
    child: Padding(padding: const EdgeInsets.all(14), child: child),
  );

  Widget _weekPlant() {
    final plant = _overview['plant_of_the_week'];
    if (plant is! Map) return const SizedBox.shrink();
    final photo = plant['photo_url']?.toString() ?? '';
    return Card(
      color: const Color(0xFFF5E5A8),
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showPlant(plant),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: photo.isNotEmpty
                    ? _image(photo, height: 64)
                    : Container(
                        decoration: BoxDecoration(
                          color: AppColors.brandTint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.spa, color: AppColors.brand),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PLANT OF THE WEEK',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      plant['name']?.toString() ?? '',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      plant['short_line']?.toString() ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              if (_overview['can_moderate'] == true)
                TextButton(
                  onPressed: _changeWeekPlant,
                  child: const Text('Change'),
                ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _changeWeekPlant() async {
    try {
      final plants = await _api.getPlants();
      if (!mounted) return;
      final selected = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(title: Text('Choose plant of the week')),
              ...plants.map(
                (plant) => ListTile(
                  title: Text(plant['name'].toString()),
                  onTap: () => Navigator.pop(ctx, plant),
                ),
              ),
            ],
          ),
        ),
      );
      if (selected != null) {
        await _api.setPlantOfWeek(selected['id'].toString());
        await _refresh();
      }
    } catch (e) {
      _message(e.toString());
    }
  }

  void _showPlant(Map<dynamic, dynamic> plant) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Plant of the week',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                plant['name']?.toString() ?? '',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              Text(
                plant['scientific_name']?.toString() ?? '',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 10),
              Text(plant['description']?.toString() ?? ''),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _empty(
    String title,
    String subtitle,
    String button,
    VoidCallback onTap,
  ) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 14),
      child: Column(
        children: [
          const Icon(Icons.spa_outlined, size: 32, color: AppColors.brand),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.inkSoft),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onTap, child: Text(button)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        title: const Text('Garden'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: IconButton(
              tooltip: 'New post',
              onPressed: () =>
                  _requireLogin('share a post', () => _openComposer()),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.brandSoft,
                fixedSize: const Size(40, 40),
              ),
              icon: const Icon(Icons.add, color: AppColors.ink, size: 24),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              children: [
                FadingRow(
                  children: [
                    for (final entry in _filterNames.entries) ...[
                      // A thin line splits plant types from Popular and My posts
                      if (entry.key == 'comments')
                        Container(width: 1, height: 24, color: AppColors.line),
                      PillChip(
                        label: entry.value,
                        selected: _filter == entry.key,
                        onTap: () => _filterTo(entry.key),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                if (_overview['plant_of_the_week'] != null) _weekPlant(),
                if (_loading && _posts.isEmpty) ...[
                  for (var i = 0; i < 2; i++)
                    _featureCard(
                      Column(
                        children: [
                          Container(height: 14, color: AppColors.brandTint),
                          const SizedBox(height: 12),
                          Container(height: 230, color: AppColors.brandTint),
                        ],
                      ),
                    ),
                ] else if (_error != null)
                  _empty(
                    "Couldn't load the garden",
                    _error!,
                    'Try again',
                    _refresh,
                  )
                else if (_posts.isEmpty)
                  _filter == 'mine'
                      ? _empty(
                          "You haven't posted yet",
                          'Share what is growing in your garden.',
                          'Share a post',
                          () => _requireLogin(
                            'share a post',
                            () => _openComposer(),
                          ),
                        )
                      : _empty(
                          'No posts here yet',
                          'Nobody has posted about this category.',
                          'See all posts',
                          () => _filterTo('all'),
                        )
                else
                  for (final (i, post) in _posts.indexed)
                    EnterUp(
                      key: ValueKey(post['id']),
                      index: i,
                      child: Pressable(child: _postCard(post)),
                    ),
                if ((_overview['upcoming_events'] as List?)?.isNotEmpty == true)
                  _featureCard(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Upcoming events',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        ...(_overview['upcoming_events'] as List).map(
                          (event) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.event,
                              color: AppColors.brand,
                            ),
                            title: Text(event['name'].toString()),
                            subtitle: Text(event['location']?.toString() ?? ''),
                          ),
                        ),
                      ],
                    ),
                  ),
                if ((_overview['garden_tip'] ?? '').toString().isNotEmpty)
                  _featureCard(
                    Row(
                      children: [
                        const Icon(
                          Icons.lightbulb_outline,
                          color: AppColors.brand,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Today's tip: ${_overview['garden_tip']}",
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// First letter of a name for the avatar circle, or "?" when there is none.
/// Up to two initials, like "WG" for "w gardener".
String _initials(Object? name) {
  final words = (name?.toString().trim() ?? '')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return '?';
  return words.take(2).map((w) => w[0].toUpperCase()).join();
}

/// Each gardener keeps the same avatar colour (pink, lilac, butter or soft green).
Color _avatarColor(Object? username) {
  const colors = [
    Color(0xFFFFB8B9),
    Color(0xFFD1D4FF),
    Color(0xFFF5E5A8),
    AppColors.brandSoft,
  ];
  final text = username?.toString() ?? '';
  return colors[text.codeUnits.fold<int>(
        0,
        (hash, c) => (hash * 31 + c) & 0x7fffffff,
      ) %
      colors.length];
}

String _plural(Object? count, String word) {
  final n = count is num ? count.toInt() : int.tryParse('$count') ?? 0;
  return '$n ${n == 1 ? word : '${word}s'}';
}
