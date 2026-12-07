import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../services/event_service.dart' show ApiException;
import '../theme/app_theme.dart';
import '../widgets/auth_text_field.dart';

/// "Delete your account?" The person types their password and ticks a box.
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key, this.onDelete});

  /// Called with the password and the ticked box. Throw an ApiException with
  /// fieldErrors ("password", "confirm") to show the messages under the fields.
  final Future<void> Function(String password, bool confirmed)? onDelete;

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _confirmed = false;
  bool _deleting = false;
  String? _confirmError;
  Map<String, String> _serverErrors = const {};
  String? _formError;

  static const _goesWithIt = [
    'Your profile, photos and badges',
    'Your garden posts and comments',
    'The events you host, and their RSVPs',
    'Your goals and plant collections',
  ];

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final onDelete = widget.onDelete;
    if (onDelete == null || _deleting) return;
    final passwordOk = _formKey.currentState!.validate();
    final confirmError = _confirmed ? null : 'Please tick the box to confirm.';
    setState(() => _confirmError = confirmError);
    if (!passwordOk || confirmError != null) return;
    setState(() {
      _deleting = true;
      _serverErrors = const {};
      _formError = null;
    });
    try {
      await onDelete(_password.text, _confirmed);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _serverErrors = error.fieldErrors;
        _formError = error.fieldErrors.isEmpty ? error.message : null;
      });
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final confirmError = _confirmError ?? _serverErrors['confirm'];
    return Scaffold(
      appBar: AppBar(title: const Text('Delete account')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Delete your account?', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                "This can't be undone. These go with it:",
                style: TextStyle(fontSize: 16, color: AppColors.inkSoft),
              ),
              const SizedBox(height: 12),
              for (final item in _goesWithIt)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.remove_circle_outline, size: 20, color: AppColors.danger),
                      const SizedBox(width: 8),
                      Expanded(child: Text(item, style: const TextStyle(fontSize: 16))),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              AuthTextField(
                label: 'Your password',
                controller: _password,
                hint: 'Type your password',
                obscureText: true,
                errorText: _serverErrors['password'],
                validator: (value) => (value == null || value.isEmpty) ? 'Please enter your password.' : null,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: _confirmed,
                onChanged: (value) => setState(() {
                  _confirmed = value ?? false;
                  _confirmError = null;
                }),
                title: const Text("I understand this can't be undone"),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              if (confirmError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(confirmError, style: const TextStyle(fontSize: 14, color: AppColors.danger)),
                ),
              if (_formError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_formError!, style: const TextStyle(fontSize: 14, color: AppColors.danger)),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _deleting ? null : _delete,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: AppColors.danger,
                ),
                child: Text(_deleting ? 'Deleting...' : 'Delete my account'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => context.pop(),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: const Text('Keep my account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
