import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router/routes.dart';
import '../services/event_service.dart' show ApiException;
import '../theme/app_theme.dart';
import '../utils/auth_validators.dart';
import '../widgets/auth_text_field.dart';

/// What the register form sends.
class RegisterData {
  const RegisterData({
    required this.username,
    required this.email,
    required this.password,
    required this.confirmPassword,
    required this.agreed,
  });

  final String username;
  final String email;
  final String password;
  final String confirmPassword;
  final bool agreed;
}

/// "Join the garden" screen. Outside the tab bar.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.onRegister, this.onClose});

  /// Shown as a close button when set (the router passes it).
  final VoidCallback? onClose;

  /// Called when the person taps Create account. Throw an ApiException with
  /// fieldErrors to show the messages under the right fields.
  final Future<void> Function(RegisterData data)? onRegister;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _agreed = false;
  String? _agreeError;
  bool _submitting = false;
  // Messages from the server, keyed like the Django API: username, email,
  // password1, password2, agree_terms.
  Map<String, String> _serverErrors = const {};
  String? _formError;

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final onRegister = widget.onRegister;
    if (onRegister == null || _submitting) return;
    final fieldsOk = _formKey.currentState!.validate();
    final agreeError = AuthValidators.agreed(_agreed);
    setState(() => _agreeError = agreeError);
    if (!fieldsOk || agreeError != null) return;
    setState(() {
      _submitting = true;
      _serverErrors = const {};
      _formError = null;
    });
    try {
      await onRegister(RegisterData(
        username: _username.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        confirmPassword: _confirm.text,
        agreed: _agreed,
      ));
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _serverErrors = error.fieldErrors;
        _formError = error.fieldErrors.isEmpty ? error.message : null;
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      // A way out for guests: back to where they came from, or to the Garden
      appBar: widget.onClose == null ? null : AppBar(
        // Page colour (not transparent) so the clock and battery stay dark and readable
        backgroundColor: AppColors.page,
        leading: IconButton(tooltip: 'Close', icon: const Icon(Icons.close), onPressed: widget.onClose),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, widget.onClose == null ? 48 : 8, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Join the garden', style: text.headlineMedium),
                    const SizedBox(height: 8),
                    const Text(
                      'Share your plants, host events and learn from other gardeners.',
                      style: TextStyle(fontSize: 16, color: AppColors.inkSoft),
                    ),
                    const SizedBox(height: 24),
                    AuthTextField(
                      label: 'Username',
                      controller: _username,
                      hint: 'Pick a name people will see',
                      errorText: _serverErrors['username'],
                      validator: AuthValidators.username,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    AuthTextField(
                      label: 'Email',
                      controller: _email,
                      hint: 'you@example.com',
                      errorText: _serverErrors['email'],
                      validator: AuthValidators.email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    AuthTextField(
                      label: 'Password',
                      controller: _password,
                      hint: 'At least 8 characters',
                      helper: 'Not only numbers, and not too close to your username.',
                      errorText: _serverErrors['password1'],
                      validator: (value) => AuthValidators.password(value, username: _username.text),
                      obscureText: true,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    AuthTextField(
                      label: 'Confirm password',
                      controller: _confirm,
                      hint: 'Type it again',
                      errorText: _serverErrors['password2'],
                      validator: (value) => AuthValidators.confirmPassword(value, _password.text),
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      value: _agreed,
                      onChanged: (value) => setState(() {
                        _agreed = value ?? false;
                        _agreeError = null;
                      }),
                      title: const Text('I agree to be a kind neighbor'),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                    if ((_agreeError ?? _serverErrors['agree_terms']) != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          (_agreeError ?? _serverErrors['agree_terms'])!,
                          style: const TextStyle(fontSize: 14, color: AppColors.danger),
                        ),
                      ),
                    if (_formError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(_formError!, style: const TextStyle(fontSize: 14, color: AppColors.danger)),
                      ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _submitting ? null : _submit,
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                      child: Text(_submitting ? 'Creating account...' : 'Create account'),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: TextButton(
                        onPressed: () => context.go(AppRoutes.login),
                        child: const Text('Already have an account? Log in'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
