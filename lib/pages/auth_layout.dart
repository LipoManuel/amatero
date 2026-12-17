import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/common.dart';

/// Δύο στήλες σε desktop (brand αριστερά, φόρμα δεξιά), στοιβαγμένα σε μικρές οθόνες.
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.headline, required this.form, this.extra});
  final String headline;
  final Widget form;
  final Widget? extra;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 1000;
          final brand = Container(
            color: AppColors.brand,
            padding: EdgeInsets.symmetric(horizontal: wide ? 64 : 24, vertical: wide ? 56 : 28),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: wide ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start, children: [
              const Logo(size: 44, textSize: 28),
              SizedBox(height: wide ? 0 : 20),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text.rich(TextSpan(children: [
                  TextSpan(text: '$headline '),
                  const TextSpan(text: 'ψηφιακά.', style: TextStyle(color: AppColors.accent)),
                ]), style: display(wide ? 52 : 28, color: Colors.white, weight: FontWeight.w700)),
                if (extra != null) ...[const SizedBox(height: 24), extra!],
              ]),
              if (wide) const Text('© 2026 Amatero', style: TextStyle(fontSize: 13, color: Color(0x99FFFFFF))),
            ]),
          );
          final formBox = Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: wide ? 56 : 28),
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: form),
            ),
          );
          return wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: brand), Expanded(child: formBox)])
              : SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [brand, formBox]));
        }),
      );
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      );
}

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
