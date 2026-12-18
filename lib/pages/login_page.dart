import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme.dart';
import 'auth_layout.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true, _busy = false;

  Future<void> _login() async {
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(email: _email.text.trim(), password: _pass.text);
      if (mounted) context.go('/admin');
    } on AuthException catch (e) {
      if (!mounted) return;
      showMessage(context, e.code == 'email_not_confirmed'
              ? 'Επιβεβαίωσε πρώτα το email σου.'
              : e.code == 'user_banned'
                  ? 'Ο λογαριασμός σου έχει απενεργοποιηθεί.'
                  : 'Λάθος email ή κωδικός.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      showMessage(context, 'Γράψε πρώτα το email σου.');
      return;
    }
    await Supabase.instance.client.auth.resetPasswordForEmail(email, redirectTo: '${Uri.base.origin}/login');
    if (mounted) showMessage(context, 'Σου στείλαμε email για νέο κωδικό.');
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
        headline: 'Το ερασιτεχνικό ποδόσφαιρο,',
        form: AutofillGroup(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Καλώς ήρθες', style: display(32, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Συνδέσου για να διαχειριστείς την Ένωση ή την ομάδα σου.', style: TextStyle(fontSize: 15, color: AppColors.muted)),
            const SizedBox(height: 24),
            const FieldLabel('Email'),
            TextField(controller: _email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email]),
            const SizedBox(height: 16),
            Row(children: [
              const Expanded(child: FieldLabel('Κωδικός')),
              TextButton(onPressed: _forgot, child: const Text('Ξέχασες τον κωδικό;')),
            ]),
            TextField(
              controller: _pass,
              obscureText: _hide,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _login(),
              decoration: InputDecoration(
                suffixIcon: IconButton(
                  tooltip: _hide ? 'Εμφάνιση κωδικού' : 'Απόκρυψη κωδικού',
                  icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _busy ? null : _login, child: Text(_busy ? 'Σύνδεση…' : 'Σύνδεση')),
            const SizedBox(height: 20),
            OutlinedButton(onPressed: () => context.go('/register'), child: const Text('Εγγραφή νέου λογαριασμού')),
            const SizedBox(height: 10),
            const Text('Η εγγραφή εγκρίνεται από την Ένωση ή την ομάδα του Amatero.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.muted)),
            const SizedBox(height: 16),
            TextButton(onPressed: () => context.go('/'), child: const Text('← Επιστροφή στην αρχική')),
          ]),
        ),
      );
}
