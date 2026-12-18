import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/repo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/selector_card.dart';

enum CompetitionView {
  results('apotelesmata', 'Αποτελέσματα', Icons.scoreboard_outlined),
  standings('vathmologia', 'Βαθμολογία', Icons.format_list_numbered),
  fixtures('programma', 'Πρόγραμμα', Icons.calendar_month_outlined);

  const CompetitionView(this.slug, this.label, this.icon);
  final String slug;
  final String label;
  final IconData icon;
}

class CompetitionPage extends StatefulWidget {
  const CompetitionPage({super.key, required this.view, this.competitionId});
  final CompetitionView view;
  final String? competitionId;
  @override
  State<CompetitionPage> createState() => _CompetitionPageState();
}

class _CompetitionPageState extends State<CompetitionPage> {
  String? _compId;
  String _title = '';
  List<Match> _matches = [];
  List<StandingRow> _table = [];
  TableZones? _zones;
  int? _matchday;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(CompetitionPage old) {
    super.didUpdateWidget(old);
    if (old.view != widget.view || old.competitionId != widget.competitionId) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _compId = widget.competitionId ?? await Repo.firstCompetitionId();
      if (_compId == null) {
        _title = '';
        _matches = [];
        _table = [];
      } else {
        _title = await Repo.competitionTitle(_compId!);
        if (widget.view == CompetitionView.standings) {
          final table = await Repo.standings(_compId!);
          final zones = TableZones.fromSettings(await Repo.competitionSettings(_compId!));
          final matches = await Repo.matches(_compId!);
          // Όλοι οι συμμετέχοντες, και όσοι δεν έχουν παίξει ακόμα, με μηδέν.
          final names = {...await Repo.participants(_compId!), for (final m in matches.where((m) => m.matchday < semiMatchday)) ...[m.home, m.away]};
          final have = {for (final r in table) r.club};
          table.addAll([for (final n in names) if (!have.contains(n)) StandingRow.empty(n)]);
          final results = [
            for (final m in matches)
              if (m.finished && m.matchday < semiMatchday && m.homeScore != null && m.awayScore != null)
                (m.home, m.away, m.homeScore!, m.awayScore!),
          ];
          _zones = zones;
          _table = sortStandings(table,
              key: (r) => r.club,
              name: (r) => r.club,
              pts: (r) => r.points,
              gd: (r) => r.goalDiff,
              gf: (r) => r.goalsFor,
              results: results,
              tiebreak: zones.tiebreak);
        } else {
          _matches = await Repo.matches(_compId!);
          final wanted = _matches.where((m) => widget.view == CompetitionView.results ? m.finished : !m.finished).map((m) => m.matchday).toSet().toList()..sort();
          _matchday = wanted.isEmpty ? null : (widget.view == CompetitionView.results ? wanted.last : wanted.first);
        }
      }
      _error = null;
    } catch (e) {
      _error = 'Δεν φόρτωσαν τα δεδομένα. Δοκίμασε ξανά.';
    }
    if (mounted) setState(() => _loading = false);
  }

  List<int> get _matchdays {
    final s = _matches.where((m) => widget.view == CompetitionView.results ? m.finished : !m.finished).map((m) => m.matchday).toSet().toList()..sort();
    return s;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const SiteHeader(),
        body: LayoutBuilder(builder: (context, c) {
          final desktop = c.maxWidth >= 1000;
          final content = _content(desktop);
          return SingleChildScrollView(
            child: Column(children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: Padding(
                    padding: EdgeInsets.all(desktop ? 24 : 16),
                    child: desktop
                        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: content),
                            const SizedBox(width: 32),
                            SizedBox(width: 360, child: SelectorCard(active: widget.view, initialCompetitionId: _compId, key: ValueKey(_compId))),
                          ])
                        : content,
                  ),
                ),
              ),
              const SiteFooter(),
            ]),
          );
        }),
      );

  Widget _content(bool desktop) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        TextButton.icon(onPressed: () => context.go('/'), icon: const Icon(Icons.chevron_left), label: const Text('Αρχική')),
      ]),
      const SizedBox(height: 4),
      if (_title.isNotEmpty) Text(_title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
      const SizedBox(height: 4),
      Text(widget.view.label, style: display(desktop ? 40 : 28)),
      const SizedBox(height: 16),
      if (!desktop) ...[
        _Segments(active: widget.view, compId: _compId),
        const SizedBox(height: 16),
      ],
      if (_loading)
        const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()))
      else if (_error != null)
        Text(_error!, style: const TextStyle(color: Colors.red))
      else if (_compId == null)
        const Text('Δεν υπάρχουν ακόμα διοργανώσεις.')
      else
        switch (widget.view) {
          CompetitionView.standings => _StandingsTable(rows: _table, full: desktop, zones: _zones),
          _ => _matchList(desktop),
        },
    ]);
  }

  Widget _matchList(bool desktop) {
    final days = _matchdays;
    if (_matchday == null) {
      return Text(widget.view == CompetitionView.results ? 'Δεν υπάρχουν ακόμα αποτελέσματα.' : 'Δεν υπάρχουν προγραμματισμένοι αγώνες.');
    }
    final idx = days.indexOf(_matchday!);
    final list = _matches.where((m) => m.matchday == _matchday && (widget.view == CompetitionView.results ? m.finished : !m.finished)).toList();
    final groups = <String, List<Match>>{};
    for (final m in list) {
      groups.putIfAbsent(m.kickoff == null ? 'Χωρίς ημερομηνία' : dayLabel(m.kickoff!), () => []).add(m);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        IconButton.outlined(
          tooltip: 'Προηγούμενη αγωνιστική',
          onPressed: idx > 0 ? () => setState(() => _matchday = days[idx - 1]) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(child: Text(roundLabel(_matchday!), textAlign: TextAlign.center, style: display(17, weight: FontWeight.w700))),
        IconButton.outlined(
          tooltip: 'Επόμενη αγωνιστική',
          onPressed: idx < days.length - 1 ? () => setState(() => _matchday = days[idx + 1]) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ]),
      const SizedBox(height: 12),
      for (final e in groups.entries) ...[
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Text(upperGr(e.key), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1, color: AppColors.muted)),
        ),
        for (final m in e.value) Padding(padding: const EdgeInsets.only(bottom: 8), child: widget.view == CompetitionView.results ? _ResultCard(m) : _FixtureCard(m)),
      ],
    ]);
  }
}

class _Segments extends StatelessWidget {
  const _Segments({required this.active, required this.compId});
  final CompetitionView active;
  final String? compId;
  @override
  Widget build(BuildContext context) => SegmentedButton<CompetitionView>(
        showSelectedIcon: false,
        segments: [for (final v in CompetitionView.values) ButtonSegment(value: v, label: Text(v.label))],
        selected: {active},
        onSelectionChanged: (s) => context.go('/${s.first.slug}${compId == null ? '' : '?c=$compId'}'),
      );
}

class _ResultCard extends StatelessWidget {
  const _ResultCard(this.m);
  final Match m;
  @override
  Widget build(BuildContext context) {
    final hw = (m.homeScore ?? 0) > (m.awayScore ?? 0) ? FontWeight.w700 : FontWeight.w500;
    final aw = (m.awayScore ?? 0) > (m.homeScore ?? 0) ? FontWeight.w700 : FontWeight.w500;
    return AppCard(
      child: Column(children: [
        Row(children: [
          const Text('ΤΕΛΙΚΟ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: Color(0xFF33413B))),
          const Spacer(),
          if (m.htHome != null && m.htAway != null)
            Text('Ημ. ${m.htHome} – ${m.htAway}   ', style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
          Text(m.venue ?? '', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Row(children: [Crest(m.home), const SizedBox(width: 8), Flexible(child: Text(m.home, style: TextStyle(fontSize: 15, fontWeight: hw)))])),
          Container(
            constraints: const BoxConstraints(minWidth: 64),
            height: 32,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(8)),
            child: Text('${m.homeScore} – ${m.awayScore}', style: display(17, color: Colors.white, weight: FontWeight.w700)),
          ),
          Expanded(
            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              Flexible(child: Text(m.away, textAlign: TextAlign.right, style: TextStyle(fontSize: 15, fontWeight: aw))),
              const SizedBox(width: 8),
              Crest(m.away),
            ]),
          ),
        ]),
      ]),
    );
  }
}

class _FixtureCard extends StatelessWidget {
  const _FixtureCard(this.m);
  final Match m;
  @override
  Widget build(BuildContext context) => AppCard(
        child: Row(children: [
          SizedBox(width: 56, child: Text(m.kickoff == null ? '—' : hhmm(m.kickoff!), style: display(17, weight: FontWeight.w700))),
          Container(width: 1, height: 64, color: AppColors.line),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Crest(m.home, size: 20), const SizedBox(width: 8), Text(m.home, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))]),
              const SizedBox(height: 4),
              Row(children: [Crest(m.away, size: 20), const SizedBox(width: 8), Text(m.away, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))]),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.place_outlined, size: 14, color: AppColors.muted),
                const SizedBox(width: 4),
                Text(m.venue ?? '', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
            ]),
          ),
          if (m.atHalftime)
            Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: zoneColors['barrage'], borderRadius: BorderRadius.circular(6)),
                child: const Text('ΗΜΙΧΡΟΝΟ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.5)),
              ),
              const SizedBox(height: 6),
              Text('${m.htHome} – ${m.htAway}', style: display(20, weight: FontWeight.w700)),
            ]),
        ]),
      );
}

class _StandingsTable extends StatelessWidget {
  const _StandingsTable({required this.rows, required this.full, this.zones});
  final List<StandingRow> rows;
  final bool full;
  final TableZones? zones;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const Text('Η βαθμολογία θα εμφανιστεί μόλις μπουν ομάδες στη διοργάνωση.');
    const head = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted);
    const cell = TextStyle(fontSize: 14, color: Color(0xFF33413B), fontFeatures: [FontFeature.tabularFigures()]);
    final cols = ['Αγ', 'Ν', 'Ι', 'Η', if (full) 'Γκολ', '+/−', 'Β'];
    Widget num(String s, {TextStyle style = cell}) => SizedBox(width: full ? 52 : 30, child: Text(s, textAlign: TextAlign.center, style: style));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(children: [
          Container(
            color: const Color(0xFFF8FAF9),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Row(children: [
              const SizedBox(width: 28, child: Text('#', textAlign: TextAlign.center, style: head)),
              const Expanded(child: Text('Ομάδα', style: head)),
              for (final c in cols) num(c, style: head),
            ]),
          ),
          for (var i = 0; i < rows.length; i++)
            Container(
              decoration: BoxDecoration(
                color: zoneColors[zones?.zoneAt(i, rows.length)]?.withValues(alpha: 0.07),
                border: Border(
                  top: i == 0 ? BorderSide.none : const BorderSide(color: Color(0xFFEEF2F0)),
                  left: BorderSide(color: zoneColors[zones?.zoneAt(i, rows.length)] ?? Colors.transparent, width: 4),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
              child: Row(children: [
                SizedBox(
                  width: 28,
                  child: Center(
                    child: i == 0
                        ? Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(6)),
                            child: const Text('1', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.brand)),
                          )
                        : Text('${i + 1}', style: cell.copyWith(color: AppColors.muted, fontWeight: FontWeight.w600)),
                  ),
                ),
                Expanded(
                  child: Row(children: [
                    Crest(rows[i].club, size: 24),
                    const SizedBox(width: 8),
                    Flexible(child: Text(rows[i].club, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                  ]),
                ),
                num('${rows[i].played}'),
                num('${rows[i].won}'),
                num('${rows[i].drawn}'),
                num('${rows[i].lost}'),
                if (full) num('${rows[i].goalsFor}:${rows[i].goalsAgainst}'),
                num(rows[i].goalDiff > 0 ? '+${rows[i].goalDiff}' : (rows[i].goalDiff < 0 ? '−${-rows[i].goalDiff}' : '0')),
                num('${rows[i].points}', style: cell.copyWith(fontWeight: FontWeight.w700, color: AppColors.ink)),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      if (zones != null && !zones!.isEmpty) ...[
        ZoneLegend(zones: zones!),
        const SizedBox(height: 8),
      ],
      const Text('Ενημερώνεται αυτόματα με κάθε τελικό αποτέλεσμα.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
    ]);
  }
}

/// Υπόμνημα ζωνών κάτω από τη βαθμολογία.
class ZoneLegend extends StatelessWidget {
  const ZoneLegend({super.key, required this.zones});
  final TableZones zones;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 16, runSpacing: 6, children: [
        for (final (z, text) in zones.legend())
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: zoneColors[z], borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 6),
            Text(text, style: const TextStyle(fontSize: 13)),
          ]),
      ]);
}
