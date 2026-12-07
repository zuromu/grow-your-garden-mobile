import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/profile.dart';
import '../providers/profile_provider.dart';
import '../router/routes.dart';
import '../services/event_service.dart' show ApiException;
import '../theme/app_theme.dart';
import '../widgets/auth_text_field.dart';

const _imageLinkError = 'Please paste a full image link, starting with https://';

/// Edit profile: name, bio, location, growing style and pictures.
/// Only what changed is sent to the API.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, required this.profile});

  final Profile profile;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late final TextEditingController _location;
  late final TextEditingController _picture;
  late final TextEditingController _banner;
  late String _style;
  bool _removeBanner = false;
  bool _saving = false;
  Map<String, String> _serverErrors = const {};
  String? _formError;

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
    if (picture != _initial.profilePicture) {
      if (picture.isEmpty) {
        changes['remove_picture'] = true;
      } else {
        changes['picture_url'] = picture;
      }
    }
    final banner = _banner.text.trim();
    if (_removeBanner || (banner.isEmpty && _initial.coverImage.isNotEmpty)) {
      changes['remove_banner'] = true;
    } else if (banner != _initial.coverImage) {
      changes['banner_url'] = banner;
    }
    return changes;
  }

  String? _linkValidator(String? value) {
    final link = value?.trim() ?? '';
    if (link.isEmpty || link == _initial.profilePicture || link == _initial.coverImage) return null;
    return link.startsWith('https://') ? null : _imageLinkError;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final changes = _changes();
    if (changes.isEmpty) {
      context.pop();
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final profiles = context.read<ProfileProvider>();
    setState(() {
      _saving = true;
      _serverErrors = const {};
      _formError = null;
    });
    try {
      await profiles.update(changes);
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
        _formError = error.fieldErrors.isEmpty
            ? error.message
            : "Couldn't save your profile. Check the highlighted fields.";
      });
    }
  }

  Future<bool> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave without saving?'),
        content: const Text('Your changes to your profile will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep editing')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return leave == true;
  }

  @override
  Widget build(BuildContext context) {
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
        appBar: AppBar(title: const Text('Edit profile')),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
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
                AuthTextField(
                  label: 'Profile picture link',
                  controller: _picture,
                  hint: 'https://',
                  errorText: _serverErrors['picture_url'],
                  keyboardType: TextInputType.url,
                  validator: _linkValidator,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  label: 'Banner link',
                  controller: _banner,
                  hint: 'https://',
                  errorText: _serverErrors['banner_url'],
                  keyboardType: TextInputType.url,
                  validator: _linkValidator,
                  onChanged: (_) => setState(() => _removeBanner = false),
                ),
                if (_initial.coverImage.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => setState(() {
                        _removeBanner = true;
                        _banner.clear();
                      }),
                      child: const Text('Remove my banner'),
                    ),
                  ),
                const SizedBox(height: 24),
                if (_formError != null) ...[
                  Text(_formError!, style: const TextStyle(fontSize: 14, color: AppColors.danger)),
                  const SizedBox(height: 12),
                ],
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  child: Text(_saving ? 'Saving...' : 'Save changes'),
                ),
              ],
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
