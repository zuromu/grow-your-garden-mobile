/// Every path of the login, register and profile pages in one place,
/// so no page types a path by hand.
class AppRoutes {
  const AppRoutes._();

  static const login = '/login';
  static const register = '/register';
  static const you = '/you';
  static const achievements = '/achievements';
  static const settings = '/settings';
  static const editProfile = '/edit-profile';
  static const favoritePlant = '/favorite-plant';
  static const deleteAccount = '/delete-account';
  static const profilePattern = '/profile/:username';

  /// Another gardener's profile.
  static String profile(String username) => '/profile/${Uri.encodeComponent(username)}';
}
