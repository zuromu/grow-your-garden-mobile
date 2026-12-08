/// Checks for the login and register forms. Each returns one plain sentence
/// to show under the field, or null when the value is fine. The wording matches
/// the Django API, so a message looks the same before and after the server.
class AuthValidators {
  const AuthValidators._();

  static final _usernameChars = RegExp(r'^[\w.@+-]+$');
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Login only needs something typed. The server checks the account.
  static String? loginUsername(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Please enter your username.' : null;

  static String? loginPassword(String? value) =>
      (value == null || value.isEmpty) ? 'Please enter your password.' : null;

  static String? username(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Please enter a username.';
    if (name.length > 150) return 'Username can be at most 150 characters.';
    if (!_usernameChars.hasMatch(name)) {
      return 'Use only letters, numbers and @/./+/-/_ in your username.';
    }
    return null;
  }

  static String? email(String? value) {
    final mail = value?.trim() ?? '';
    if (mail.isEmpty) return 'Please enter your email.';
    if (!_email.hasMatch(mail)) return 'Please enter a valid email address.';
    return null;
  }

  /// [username] is the current username field, so the password cannot be
  /// too close to it.
  static String? password(String? value, {String username = ''}) {
    final pass = value ?? '';
    if (pass.isEmpty) return 'Please enter a password.';
    if (pass.length < 8) return 'This password is too short. It needs at least 8 characters.';
    if (RegExp(r'^\d+$').hasMatch(pass)) return 'This password is only numbers.';
    final name = username.trim().toLowerCase();
    if (name.length >= 3 && pass.toLowerCase().contains(name)) {
      return 'This password is too close to your username.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'Please type your password again.';
    if (value != password) return "The two passwords don't match.";
    return null;
  }

  static String? agreed(bool? value) =>
      value == true ? null : 'Please agree to be a kind neighbor to join.';
}
