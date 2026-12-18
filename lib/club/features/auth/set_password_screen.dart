import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/crest.dart';
import 'auth_controller.dart';

/// Shown after an invite or password-reset link: the user picks a password.
/// The router moves on once it's saved.
class SetPasswordScreen extends ConsumerStatefulWidget {
  const SetPasswordScreen({super.key});

  @override
  ConsumerState<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends ConsumerState<SetPasswordScreen> {
  static const _minLength = 8;

  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  var _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .setPassword(_password.text);
      // Opened from Profile ("Αλλαγή κωδικού"): go back. After an invite or a
      // temporary password the router moves on by itself.
      if (mounted && Navigator.of(context).canPop()) {
        context.showSnack(context.l10n.saved);
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) context.showSnack(context.l10n.genericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final name = ref.watch(authControllerProvider)?.firstName;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: Navigator.of(context).canPop(),
        title: Text(l.setPasswordTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: PaddedCard(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: Crest(size: 64)),
                    const SizedBox(height: 16),
                    if (name != null && name.isNotEmpty)
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: context.text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    Text(
                      l.setPasswordIntro,
                      textAlign: TextAlign.center,
                      style: context.text.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        labelText: l.newPasswordLabel,
                        helperText: l.passwordTooShort,
                      ),
                      validator: (value) => (value ?? '').length < _minLength
                          ? l.passwordTooShort
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirm,
                      obscureText: true,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        labelText: l.confirmPasswordLabel,
                      ),
                      onFieldSubmitted: (_) => _save(),
                      validator: (value) =>
                          value != _password.text ? l.passwordsDontMatch : null,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy ? null : _save,
                      child: Text(l.setPasswordButton),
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
