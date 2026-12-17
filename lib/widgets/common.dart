import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 34, this.textSize = 22, this.color = Colors.white});
  final double size, textSize;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(size * 0.25)),
          child: CustomPaint(painter: _MarkPainter()),
        ),
        const SizedBox(width: 10),
        Text('amatero', style: display(textSize, color: color)),
      ]);
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = AppColors.brand
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * 0.08
      ..strokeCap = StrokeCap.round;
    final c = Offset(s.width / 2, s.height / 2);
    canvas.drawCircle(c, s.width * 0.19, p);
    canvas.drawLine(Offset(c.dx, s.height * 0.18), Offset(c.dx, s.height * 0.82), p);
    canvas.drawCircle(c, s.width * 0.055, Paint()..color = AppColors.brand);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Πάνω μπάρα: λογότυπο αριστερά, ανθρωπάκι για σύνδεση δεξιά.
class SiteHeader extends StatelessWidget implements PreferredSizeWidget {
  const SiteHeader({super.key});
  @override
  Size get preferredSize => const Size.fromHeight(72);
  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.brand,
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(children: [
                  InkWell(onTap: () => context.go('/'), child: const Logo()),
                  const Spacer(),
                  Tooltip(
                    message: 'Σύνδεση',
                    child: OutlinedButton(
                      onPressed: () => context.go('/admin'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        fixedSize: const Size(44, 44),
                        padding: EdgeInsets.zero,
                        shape: const CircleBorder(),
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x47FFFFFF)),
                      ),
                      child: const Icon(Icons.person_outline, semanticLabel: 'Σύνδεση'),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

class Crest extends StatelessWidget {
  const Crest(this.name, {super.key, this.size = 28});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final letters = name.replaceAll(RegExp(r'[^A-Za-zΑ-Ωα-ωΆ-ώ]'), '');
    final initials = letters.length >= 3 ? letters.substring(0, 3).toUpperCase() : letters.toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppColors.crest, shape: BoxShape.circle),
      child: Text(_stripAccents(initials), style: TextStyle(fontSize: size * 0.32, fontWeight: FontWeight.w700, color: AppColors.brand)),
    );
  }
}

/// Κεφαλαία χωρίς τόνους, όπως γράφονται στα ελληνικά.
String upperGr(String s) => _stripAccents(s.toUpperCase());

String _stripAccents(String s) {
  const from = 'ΆΈΉΊΌΎΏΐΰ';
  const to = 'ΑΕΗΙΟΥΩΙΥ';
  var out = s;
  for (var i = 0; i < from.length; i++) {
    out = out.replaceAll(from[i], to[i]);
  }
  return out;
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(12)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        padding: padding,
        child: child,
      );
}

class SiteFooter extends StatelessWidget {
  const SiteFooter({super.key});
  @override
  Widget build(BuildContext context) => Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: const Text('© 2026 Amatero · Grassroots Football Greece',
            style: TextStyle(fontSize: 13, color: AppColors.muted)),
      );
}

const greekDays = ['Δευτέρα', 'Τρίτη', 'Τετάρτη', 'Πέμπτη', 'Παρασκευή', 'Σάββατο', 'Κυριακή'];
const greekMonths = ['Ιαν', 'Φεβ', 'Μαρ', 'Απρ', 'Μαΐ', 'Ιουν', 'Ιουλ', 'Αυγ', 'Σεπ', 'Οκτ', 'Νοε', 'Δεκ'];
String dayLabel(DateTime d) => '${greekDays[d.weekday - 1]} ${d.day} ${greekMonths[d.month - 1]}';
String hhmm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
