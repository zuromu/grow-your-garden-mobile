import 'dart:typed_data';

import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/profile.dart';
import '../providers/profile_provider.dart';
import '../router/routes.dart';
import '../services/event_service.dart' show ApiException;
import '../theme/app_theme.dart';
import '../widgets/auth_text_field.dart';

const _imageLinkError = 'Please paste a full image link, starting with https://';
const _saveFailedMessage = "Couldn't save your profile. Check the highlighted fields.";

/// Edit profile: pictures, name, bio, location, favorite plant and growing style.
/// Only what changed is sent to the API.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, required this.profile});

  final Profile profile;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late final TextEditingController _location;
  late final TextEditingController _picture;
  late final TextEditingController _banner;
  late String _style;
  final ImagePicker _picker = ImagePicker();
  XFile? _selectedPicture;
  XFile? _selectedBanner;
  bool _removeBanner = false;
  bool _saving = false;
  // Which link field is open: 'picture_url', 'banner_url' or null (closed).
  String? _linkTarget;
  Map<String, String> _serverErrors = const {};
  Map<String, String> _linkErrors = const {};

  Profile get _initial => widget.profile;
  // With no display name the API sends the username, so the field starts empty.
  String get _initialName => _initial.displayName == _initial.username ? '' : _initial.displayName;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: _initialName);
    _bio = TextEditingController(text: _initial.bio);
    _location = TextEditingController(text: _initial.location);
    _picture = TextEditingController(text: _initial.profilePicture);
    _banner = TextEditingController(text: _initial.coverImage);
    _style = _initial.growingStyle;
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _location.dispose();
    _picture.dispose();
    _banner.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _selectedPicture != null ||
      _selectedBanner != null ||
      _name.text.trim() != _initialName ||
      _bio.text != _initial.bio ||
      _location.text.trim() != _initial.location ||
      _picture.text.trim() != _initial.profilePicture ||
      _banner.text.trim() != _initial.coverImage ||
      _style != _initial.growingStyle ||
      _removeBanner;

  /// Only the fields that changed, named like the Django API.
  Map<String, dynamic> _changes() {
    final changes = <String, dynamic>{};
    if (_name.text.trim() != _initialName) changes['display_name'] = _name.text.trim();
    if (_bio.text != _initial.bio) changes['bio'] = _bio.text;
    if (_location.text.trim() != _initial.location) changes['location'] = _location.text.trim();
    if (_style != _initial.growingStyle) changes['growing_style'] = _style;
    final picture = _picture.text.trim();
    if (_selectedPicture == null && picture != _initial.profilePicture) {
      if (picture.isEmpty) {
        changes['remove_picture'] = true;
      } else {
        changes['picture_url'] = picture;
      }
    }
    final banner = _banner.text.trim();
    if (_selectedBanner == null && (_removeBanner || (banner.isEmpty && _initial.coverImage.isNotEmpty))) {
      changes['remove_banner'] = true;
    } else if (_selectedBanner == null && banner != _initial.coverImage) {
      changes['banner_url'] = banner;
    }
    return changes;
  }

  String? _linkValidator(String? value) {
    final link = value?.trim() ?? '';
    if (link.isEmpty || link == _initial.profilePicture || link == _initial.coverImage) return null;
    return link.startsWith('https://') ? null : _imageLinkError;
  }

  /// The link to preview: the typed one when valid, nothing when cleared,
  /// otherwise the saved one.
  String _previewUrl(TextEditingController controller, String saved) {
    final typed = controller.text.trim();
    if (typed.isEmpty) return '';
    return typed.startsWith('https://') ? typed : saved;
  }

  void _openLink(String target) => setState(() => _linkTarget = target);

  Future<void> _uploadPhoto() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (image == null || !mounted) return;
    setState(() {
      _selectedPicture = image;
      _picture.clear();
    });
  }

  Future<void> _uploadBanner() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 2000,
    );
    if (image == null || !mounted) return;
    setState(() {
      _selectedBanner = image;
      _removeBanner = false;
      _banner.clear();
      if (_linkTarget == 'banner_url') _linkTarget = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final messenger = ScaffoldMessenger.of(context);

    final linkErrors = <String, String>{
      if (_linkValidator(_picture.text) != null) 'picture_url': _imageLinkError,
      if (_linkValidator(_banner.text) != null) 'banner_url': _imageLinkError,
    };
    if (linkErrors.isNotEmpty) {
      setState(() {
        _linkErrors = linkErrors;
        _linkTarget = linkErrors.containsKey('picture_url') ? 'picture_url' : 'banner_url';
      });
      messenger.showSnackBar(const SnackBar(content: Text(_saveFailedMessage)));
      return;
    }

    final changes = _changes();
    if (changes.isEmpty && _selectedPicture == null && _selectedBanner == null) {
      context.pop();
      return;
    }
    final profiles = context.read<ProfileProvider>();
    setState(() {
      _saving = true;
      _serverErrors = const {};
      _linkErrors = const {};
    });
    try {
      await profiles.updateWithImages(
        changes,
        picture: _selectedPicture,
        banner: _selectedBanner,
      );
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text('Profile updated. Your changes are live.')));
      // Nothing left to lose, so leaving does not ask.
      setState(() => _saving = false);
      context.pop();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _serverErrors = error.fieldErrors;
        if (error.fieldErrors.containsKey('picture_url')) {
          _linkTarget = 'picture_url';
        } else if (error.fieldErrors.containsKey('banner_url')) {
          _linkTarget = 'banner_url';
        }
      });
      messenger.showSnackBar(
        SnackBar(content: Text(error.fieldErrors.isEmpty ? error.message : _saveFailedMessage)),
      );
    }
  }

  Future<bool> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Leave without saving?',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your changes to your profile will be lost.',
                style: TextStyle(fontSize: 14, color: AppColors.inkSoft),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: AppColors.ink, width: 1.5),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Keep editing'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: AppColors.danger.withValues(alpha: 0.3),
                        foregroundColor: AppColors.danger,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Leave'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return leave == true;
  }

  Widget _buildLinkField() {
    final isPicture = _linkTarget == 'picture_url';
    final key = _linkTarget!;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: AuthTextField(
        label: 'Image link',
        controller: isPicture ? _picture : _banner,
        hint: 'https://',
        errorText: _linkErrors[key] ?? _serverErrors[key],
        keyboardType: TextInputType.url,
        onChanged: (_) => setState(() {
          _linkErrors = Map.of(_linkErrors)..remove(key);
          if (!isPicture) {
            _removeBanner = false;
            _selectedBanner = null;
          } else {
            _selectedPicture = null;
          }
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pictureUrl = _previewUrl(_picture, _initial.profilePicture);
    final bannerUrl = _removeBanner ? '' : _previewUrl(_banner, _initial.coverImage);

    return PopScope(
      // After a save _dirty is stale, so saving is allowed to leave too.
      canPop: !_dirty || _saving,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (await _confirmLeave() && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Close',
            onPressed: () => Navigator.maybePop(context),
          ),
          centerTitle: false,
          titleSpacing: 0,
          title: const Text(
            'Edit profile',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Profile picture
              Row(
                children: [
                  _Avatar(url: pictureUrl, selectedFile: _selectedPicture),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Profile picture',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 16,
                          children: [
                            _ActionLink(label: 'Upload a photo', onTap: _uploadPhoto),
                            _ActionLink(label: 'Paste a link', onTap: () => _openLink('picture_url')),
                            if (_selectedPicture != null || pictureUrl.isNotEmpty)
                              _ActionLink(
                                label: 'Remove my profile picture',
                                color: AppColors.danger,
                                onTap: () => setState(() {
                                  _selectedPicture = null;
                                  _picture.clear();
                                  if (_linkTarget == 'picture_url') _linkTarget = null;
                                }),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_linkTarget == 'picture_url') _buildLinkField(),
              const SizedBox(height: 16),

              // Banner
              _Labelled(
                label: 'Banner',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BannerPreview(url: bannerUrl, selectedFile: _selectedBanner),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 16,
                      children: [
                        _ActionLink(label: 'Upload a banner', onTap: _uploadBanner),
                        _ActionLink(label: 'Paste a link', onTap: () => _openLink('banner_url')),
                        if (bannerUrl.isNotEmpty)
                          _ActionLink(
                            label: 'Remove my banner',
                            color: AppColors.danger,
                            onTap: () => setState(() {
                              _removeBanner = true;
                              _selectedBanner = null;
                              _banner.clear();
                              if (_linkTarget == 'banner_url') _linkTarget = null;
                            }),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_linkTarget == 'banner_url') _buildLinkField(),
              const SizedBox(height: 16),

              AuthTextField(
                label: 'Display name',
                controller: _name,
                helper: 'Shown instead of your username. Leave it empty to use your username.',
                errorText: _serverErrors['display_name'],
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              _Labelled(
                label: 'Bio',
                child: TextFormField(
                  controller: _bio,
                  maxLength: 300,
                  maxLines: 4,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    helperText: 'Up to 300 characters.',
                    errorText: _serverErrors['bio'],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AuthTextField(
                label: 'Location',
                controller: _location,
                hint: 'e.g. South Jakarta',
                errorText: _serverErrors['location'],
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              _Labelled(
                label: 'Favorite plant',
                child: _PlantRow(
                  name: context.watch<ProfileProvider>().profile?.favoritePlant?.name,
                  onTap: () => context.push(AppRoutes.favoritePlant),
                ),
              ),
              const SizedBox(height: 16),
              _Labelled(
                label: 'Growing style',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final style in growingStyles)
                      ChoiceChip(
                        label: Text(style),
                        selected: _style == style,
                        onSelected: (_) => setState(() => _style = style),
                      ),
                  ],
                ),
              ),
              if (_serverErrors['growing_style'] != null) ...[
                const SizedBox(height: 8),
                Text(_serverErrors['growing_style']!, style: const TextStyle(fontSize: 14, color: AppColors.danger)),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
        // Pinned save bar, like the design.
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: Text(_saving ? 'Saving...' : 'Save changes'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink)),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

/// A small bold text link, like "Paste a link" in the design.
class _ActionLink extends StatelessWidget {
  const _ActionLink({required this.label, required this.onTap, this.color = AppColors.brand});

  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.url, this.selectedFile});

  final String url;
  final XFile? selectedFile;

  @override
  Widget build(BuildContext context) {
    const size = 72.0;
    final placeholder = Container(
      width: size,
      height: size,
      color: Colors.black12,
      child: const Icon(Icons.person_outline, size: 32, color: AppColors.ink),
    );
    return ClipOval(
      child: selectedFile != null
          ? FutureBuilder<Uint8List>(
              future: selectedFile!.readAsBytes(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return placeholder;
                if (!snapshot.hasData) {
                  return SizedBox(
                    width: size,
                    height: size,
                    child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  );
                }
                return Image.memory(
                  snapshot.data!,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => placeholder,
                );
              },
            )
          : url.isEmpty
              ? placeholder
              : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

class _BannerPreview extends StatelessWidget {
  const _BannerPreview({required this.url, this.selectedFile});

  final String url;
  final XFile? selectedFile;

  @override
  Widget build(BuildContext context) {
    const height = 108.0;
    final placeholder = Container(
      height: height,
      width: double.infinity,
      color: Colors.black12,
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, size: 32, color: AppColors.ink),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: selectedFile != null
          ? FutureBuilder<Uint8List>(
              future: selectedFile!.readAsBytes(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return placeholder;
                if (!snapshot.hasData) {
                  return SizedBox(
                    height: height,
                    width: double.infinity,
                    child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  );
                }
                return Image.memory(
                  snapshot.data!,
                  height: height,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => placeholder,
                );
              },
            )
          : url.isEmpty
              ? placeholder
              : Image.network(
              url,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

/// The favorite plant as a row. Tapping it opens the plant picker.
class _PlantRow extends StatelessWidget {
  const _PlantRow({required this.name, required this.onTap});

  final String? name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Icons.local_florist_outlined, color: AppColors.brand),
        title: Text(name ?? 'Choose a favorite plant'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}