import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/context_ext.dart';
import 'auth_controller.dart';

bool isValidEmail(String value) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim());

/// "Ξέχασες τον κωδικό;": asks for the email and sends a reset link.
Future<void> showPasswordResetDialog(
  BuildContext context,
  WidgetRef ref,
  String initialEmail,
) async {
  final email = await showDialog<String>(
    context: context,
    builder: (_) => _PasswordResetDialog(initialEmail: initialEmail),
  );
  if (email == null || !context.mounted) return;
  final l = context.l10n;
  try {
    await ref.read(authControllerProvider.notifier).sendPasswordReset(email);
    // Same message whether or not the account exists.
    if (context.mounted) context.showSnack(l.resetPasswordSent);
  } catch (_) {
    if (context.mounted) context.showSnack(l.genericError);
  }
}

class _PasswordResetDialog extends StatefulWidget {
  const _PasswordResetDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail.trim());

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _send() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_email.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.resetPasswordTitle),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.resetPasswordBody),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: l.loginEmailLabel),
              onFieldSubmitted: (_) => _send(),
              validator: (value) =>
                  isValidEmail(value ?? '') ? null : l.loginInvalidEmail,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _send, child: Text(l.resetPasswordSend)),
      ],
    );
  }
}
