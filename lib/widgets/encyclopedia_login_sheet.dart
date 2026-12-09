import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

/// Requests the existing Django token login before a private collection action.
Future<bool> ensureEncyclopediaLogin(BuildContext context, String action) async {
  final username = TextEditingController();
  final password = TextEditingController();
  var busy = false;
  String? error;
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.page,
    builder: (sheetContext) => StatefulBuilder(builder: (context, update) => Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Log in to $action', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text('Your collections are private to your account.'),
        const SizedBox(height: 16),
        TextField(controller: username, textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Username')),
        const SizedBox(height: 10),
        TextField(controller: password, obscureText: true, onSubmitted: (_) {},
          decoration: const InputDecoration(labelText: 'Password')),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(error!, style: const TextStyle(color: AppColors.danger)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: busy ? null : () async {
            if (username.text.trim().isEmpty || password.text.isEmpty) {
              update(() => error = 'Enter your username and password.');
              return;
            }
            update(() { busy = true; error = null; });
            try {
              await sheetContext.read<AuthProvider>().login(username.text.trim(), password.text);
              if (sheetContext.mounted) Navigator.pop(sheetContext, true);
            } catch (e) {
              update(() { busy = false; error = e.toString(); });
            }
          },
          child: Text(busy ? 'Logging in...' : 'Log in'),
        ),
        TextButton(onPressed: () => Navigator.pop(sheetContext, false), child: const Text('Not now')),
      ]),
    )),
  );
  // No dispose: the sheet is still animating out and using its fields
  // (disposing early gives a red '_dependents.isEmpty' screen). They are freed with the sheet.
  return result ?? false;
}
