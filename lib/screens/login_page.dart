import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router/routes.dart';
import '../theme/app_theme.dart';
import '../utils/auth_validators.dart';
import '../widgets/auth_text_field.dart';

/// "Welcome back" screen. Outside the tab bar.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.onLogin, this.initialMessage, this.onClose});

  /// Shown as a close button when set (the router passes it).
  final VoidCallback? onClose;

  /// Called with the username and password when the person taps Log in.
  final Future<void> Function(String username, String password)? onLogin;

  /// A calm note under the form, like "Logged out. See you in the garden soon."
  final String? initialMessage;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final onLogin = widget.onLogin;
    if (onLogin == null || _submitting) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await onLogin(_username.text.trim(), _password.text);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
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
                  Text('Welcome back', style: text.headlineMedium),
                  const SizedBox(height: 8),
                  const Text(
                    "Log in to see what's growing in your neighborhood.",
                    style: TextStyle(fontSize: 16, color: AppColors.inkSoft),
                  ),
                  const SizedBox(height: 24),
                  if (_error != null) ...[
                    _ErrorBanner(message: _error!),
                    const SizedBox(height: 16),
                  ],
                  AuthTextField(
                    label: 'Username',
                    controller: _username,
                    hint: 'e.g. bengrows',
                    validator: AuthValidators.loginUsername,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),
                  AuthTextField(
                    label: 'Password',
                    controller: _password,
                    hint: 'Your password',
                    validator: AuthValidators.loginPassword,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _submitting ? null : _submit,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    child: Text(_submitting ? 'Logging in...' : 'Log in'),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: () => context.go(AppRoutes.register),
                      child: const Text('New here? Create an account'),
                    ),
                  ),
                  if (widget.initialMessage != null) ...[
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        widget.initialMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, color: AppColors.inkSoft),
                      ),
                    ),
                  ],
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error, size: 18, color: AppColors.danger),
        const SizedBox(width: 8),
        Expanded(
          child: Text(message, style: const TextStyle(fontSize: 14, color: AppColors.danger)),
        ),
      ],
    );
  }
}
