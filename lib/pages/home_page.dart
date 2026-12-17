import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/selector_card.dart';

/// Ενδεικτικά άρθρα μέχρι να μπει η διαχείριση νέων.
const _news = [
  ('Α΄ Κατηγορία', '13.12.2026', 'Η Άμφισσα μόνη στην κορυφή μετά το 3–1 επί της Γραβιάς',
      'Με τη νίκη της 9ης αγωνιστικής φτάνει τους 22 βαθμούς, τέσσερις πάνω από την Ιτέα.'),
  ('Αγωνιστική', '12.12.2026', 'Ισοπαλία 2–2 στο ντέρμπι Ιτέα – Δεσφίνα', ''),
  ('Α΄ Κατηγορία', '13.12.2026', 'Το Γαλαξίδι νίκησε 1–0 το Χρισσό και ανέβηκε στην 3η θέση', ''),
  ('Πρόγραμμα', '17.12.2026', '10η αγωνιστική: Δεσφίνα – Άμφισσα την Κυριακή στις 14:30', ''),
  ('Α΄ Κατηγορία', '13.12.2026', 'Το Λιδωρίκι πήρε το ντέρμπι με 2–1 επί του Ευπαλίου', ''),
];

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const SiteHeader(),
        body: LayoutBuilder(builder: (context, c) {
          final desktop = c.maxWidth >= 1000;
          final tablet = c.maxWidth >= 700;
          final news = _NewsColumn(columns: tablet ? 2 : 1, heroSize: desktop ? 36 : (tablet ? 30 : 22));
          return SingleChildScrollView(
            child: Column(children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: Padding(
                    padding: EdgeInsets.all(desktop ? 24 : 16),
                    child: desktop
                        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: news),
                            const SizedBox(width: 32),
                            const SizedBox(width: 360, child: SelectorCard()),
                          ])
                        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            SelectorCard(wide: tablet),
                            const SizedBox(height: 24),
                            news,
                          ]),
                  ),
                ),
              ),
              const SiteFooter(),
            ]),
          );
        }),
      );
}

class _NewsColumn extends StatelessWidget {
  const _NewsColumn({required this.columns, required this.heroSize});
  final int columns;
  final double heroSize;

  @override
  Widget build(BuildContext context) {
    final (tag, date, title, lead) = _news.first;
    final rest = _news.skip(1).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const AspectRatio(aspectRatio: 16 / 9, child: _PhotoPlaceholder()),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _TagRow(tag: tag, date: date, accent: true),
              const SizedBox(height: 10),
              Text(title, style: display(heroSize)),
              if (lead.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(lead, style: const TextStyle(fontSize: 16, height: 1.5, color: Color(0xFF33413B))),
              ],
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 28),
      Row(children: [
        Text('Περισσότερα νέα', style: display(20, weight: FontWeight.w700)),
        const SizedBox(width: 12),
        const Expanded(child: Divider(color: AppColors.line, thickness: 2)),
      ]),
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, c) {
        final w = (c.maxWidth - (columns - 1) * 20) / columns;
        return Wrap(spacing: 20, runSpacing: 20, children: [
          for (final (tag, date, title, _) in rest)
            SizedBox(
              width: w,
              child: AppCard(
                padding: EdgeInsets.zero,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const AspectRatio(aspectRatio: 16 / 10, child: _PhotoPlaceholder()),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _TagRow(tag: tag, date: date),
                      const SizedBox(height: 8),
                      Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.3)),
                    ]),
                  ),
                ]),
              ),
            ),
        ]);
      }),
    ]);
  }
}

class _TagRow extends StatelessWidget {
  const _TagRow({required this.tag, required this.date, this.accent = false});
  final String tag, date;
  final bool accent;
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: accent ? AppColors.accent : AppColors.ink, borderRadius: BorderRadius.circular(6)),
          child: Text(upperGr(tag),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: accent ? AppColors.brand : Colors.white)),
        ),
        const SizedBox(width: 10),
        Text(date, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
      ]);
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();
  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFFDCE6E1),
        alignment: Alignment.center,
        child: const Icon(Icons.photo_outlined, size: 40, color: Color(0xFF8A9A93)),
      );
}
