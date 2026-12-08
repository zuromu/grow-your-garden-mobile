import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../models/profile.dart';
import '../services/event_service.dart' show ApiException;
import '../services/profile_service.dart';
import 'auth_provider.dart';

enum ProfileStatus { idle, loading, ready, error }

/// The signed in gardener's own profile, for the You tab and Edit profile.
/// It empties itself when the person logs out.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider({required this._auth, this._client}) {
    _auth.addListener(_onAuthChanged);
  }

  final AuthProvider _auth;
  final http.Client? _client;

  ProfileStatus _status = ProfileStatus.idle;
  Profile? _profile;
  String? _error;

  ProfileStatus get status => _status;
  Profile? get profile => _profile;
  String? get error => _error;

  ProfileService get _service => ProfileService(client: _client, token: _auth.token);

  void _onAuthChanged() {
    if (!_auth.isLoggedIn && (_profile != null || _status != ProfileStatus.idle)) {
      _profile = null;
      _error = null;
      _status = ProfileStatus.idle;
      notifyListeners();
    }
  }

  /// Loads my profile. Also used by pull to refresh and Try again.
  Future<void> load() async {
    if (_auth.token == null || _status == ProfileStatus.loading) return;
    // Keep showing the old profile during a refresh, only the first load shows the skeleton.
    if (_profile == null) {
      _status = ProfileStatus.loading;
      notifyListeners();
    }
    try {
      _profile = await _service.getMyProfile();
      _error = null;
      _status = ProfileStatus.ready;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await _auth.expireSession();
        return;
      }
      _error = error.message;
      _status = _profile == null ? ProfileStatus.error : ProfileStatus.ready;
    }
    notifyListeners();
  }

  /// Saves changes (a PATCH) and shows the new profile right away.
  /// Throws ApiException so the form can show field errors.
  Future<void> update(Map<String, dynamic> changes) async {
    try {
      _profile = await _service.updateProfile(changes);
      _status = ProfileStatus.ready;
      _error = null;
      notifyListeners();
    } on ApiException catch (error) {
      if (error.statusCode == 401) await _auth.expireSession();
      rethrow;
    }
  }

  /// Saves text fields and optional profile/banner image files in one PATCH.
  Future<void> updateWithImages(
    Map<String, dynamic> changes, {
    XFile? picture,
    XFile? banner,
  }) async {
    try {
      _profile = await _service.updateProfileWithImages(
        changes: changes,
        picture: picture,
        banner: banner,
      );
      _status = ProfileStatus.ready;
      _error = null;
      notifyListeners();
    } on ApiException catch (error) {
      if (error.statusCode == 401) await _auth.expireSession();
      rethrow;
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
