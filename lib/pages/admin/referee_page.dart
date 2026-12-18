import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repo.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../auth_layout.dart';

const _compact = ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(0, 44)));

String _when(DateTime? d) => d == null ? 'Χωρίς ημερομηνία' : '${dayLabel(d)} · ${hhmm(d)}';

/// Πίνακας διαιτητή: οι αγώνες που του έχει αναθέσει η Ένωση και το φύλλο αγώνα.
class RefereeDashboard extends StatefulWidget {
  const RefereeDashboard({super.key, required this.me, required this.onLogout});
  final Profile me;
  final VoidCallback onLogout;
  @override
  State<RefereeDashboard> createState() => _RefereeDashboardState();
}

class _RefereeDashboardState extends State<RefereeDashboard> {
  late Future<List<RefMatch>> _future = Repo.myRefereeMatches();

  void _reload() => setState(() => _future = Repo.myRefereeMatches());

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: AppColors.ground,
          appBar: AppBar(
            backgroundColor: AppColors.brand,
            foregroundColor: Colors.white,
            toolbarHeight: 72,
            title: Row(children: [
              InkWell(onTap: () => context.go('/'), child: const Logo()),
              const SizedBox(width: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(6)),
                child: const Text('ΔΙΑΙΤΗΤΗΣ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.brand, letterSpacing: 0.5)),
              ),
            ]),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: TextButton.icon(
                  onPressed: widget.onLogout,
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  icon: const Icon(Icons.logout),
                  label: const Text('Αποσύνδεση'),
                ),
              ),
            ],
            bottom: const TabBar(
              isScrollable: true,
              labelColor: Colors.white,
              unselectedLabelColor: Color(0xB3FFFFFF),
              indicatorColor: AppColors.accent,
              tabs: [Tab(text: 'Οι αγώνες μου'), Tab(text: 'Ολοκληρωμένοι')],
            ),
          ),
          body: FutureBuilder(
            future: _future,
            builder: (context, snap) {
              if (snap.hasError) return Center(child: Text('Δεν φόρτωσαν οι αγώνες.', style: TextStyle(color: Colors.red.shade700)));
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final all = snap.data!;
              return TabBarView(children: [
                _list(all.where((m) => !m.isFinal).toList(),
                    'Δεν σου έχει ανατεθεί κάποιος αγώνας. Η Ένωση ορίζει διαιτητή από το πρόγραμμα κάθε διοργάνωσης.'),
                _list(all.where((m) => m.isFinal).toList().reversed.toList(), 'Δεν έχεις ακόμα οριστικοποιημένα φύλλα αγώνα.'),
              ]);
            },
          ),
        ),
      );

  Widget _list(List<RefMatch> ms, String empty) => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Καλώς ήρθες, ${widget.me.fullName ?? widget.me.email}', style: display(24, weight: FontWeight.w700)),
              const SizedBox(height: 16),
              if (ms.isEmpty) Text(empty, style: const TextStyle(color: AppColors.muted)),
              for (final m in ms)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        Expanded(
                          child: Text('${m.union} · ${m.competition} · ${roundLabel(m.matchday)}',
                              style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
                        ),
                        _StatusChip(m.reportStatus),
                      ]),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(child: Text(m.home, textAlign: TextAlign.right, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                        Container(
                          width: 84,
                          alignment: Alignment.center,
                          child: Text(
                            m.isFinal
                                ? '${m.homeScore} – ${m.awayScore}'
                                : (m.htHome != null ? '${m.htHome} – ${m.htAway}' : 'vs'),
                            style: display(18, weight: FontWeight.w700),
                          ),
                        ),
                        Expanded(child: Text(m.away, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                      ]),
                      const SizedBox(height: 8),
                      Text([_when(m.kickoff), if (m.venue?.isNotEmpty == true) m.venue!].join(' · '),
                          textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 6),
                      Text(
                          [
                            'Ρόλος: ${crewRoles[m.myRole]}',
                            if (m.doctor?.isNotEmpty == true) 'Γιατρός: ${m.doctor}',
                            if (m.observer?.isNotEmpty == true) 'Παρατηρητής: ${m.observer}',
                          ].join(' · '),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      if (!m.isReferee && !m.isFinal)
                        const Text('Το φύλλο αγώνα το συμπληρώνει ο διαιτητής του αγώνα.',
                            textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 13))
                      else
                      Align(
                        alignment: Alignment.center,
                        child: FilledButton.icon(
                          style: _compact,
                          onPressed: () async {
                            await Navigator.of(context).push(MaterialPageRoute(builder: (_) => MatchReportPage(match: m)));
                            _reload();
                          },
                          icon: Icon(m.isFinal ? Icons.visibility_outlined : Icons.edit_note),
                          label: Text(m.isFinal ? 'Προβολή φύλλου αγώνα' : 'Φύλλο αγώνα'),
                        ),
                      ),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);
  final String status;
  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'final' => ('Οριστικό', const Color(0xFF2E9E5B)),
      'halftime' => ('Ημίχρονο', const Color(0xFFE0A100)),
      _ => ('Εκκρεμεί', AppColors.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

/// Φύλλο αγώνα: ημίχρονο, τελικό, γκολ, κάρτες, παρατηρήσεις.
class MatchReportPage extends StatefulWidget {
  const MatchReportPage({super.key, required this.match});
  final RefMatch match;
  @override
  State<MatchReportPage> createState() => _MatchReportPageState();
}

class _MatchReportPageState extends State<MatchReportPage> {
  late int _htHome = widget.match.htHome ?? 0, _htAway = widget.match.htAway ?? 0;
  late int _home = widget.match.homeScore ?? _htHome, _away = widget.match.awayScore ?? _htAway;
  late final List<Map<String, dynamic>> _goals = [
    for (final g in (widget.match.report['goals'] as List? ?? const [])) Map<String, dynamic>.from(g as Map),
  ];
  late final List<Map<String, dynamic>> _cards = [
    for (final c in (widget.match.report['cards'] as List? ?? const [])) Map<String, dynamic>.from(c as Map),
  ];
  late final _notes = TextEditingController(text: widget.match.report['notes'] as String? ?? '');
  bool _busy = false;

  bool get _locked => widget.match.isFinal || !widget.match.isReferee;

  Map<String, dynamic> get _report => {
        'goals': _goals..sort((a, b) => ((a['minute'] as int?) ?? 0).compareTo((b['minute'] as int?) ?? 0)),
        'cards': _cards..sort((a, b) => ((a['minute'] as int?) ?? 0).compareTo((b['minute'] as int?) ?? 0)),
        if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
      };

  Future<void> _submit(String stage) async {
    if (stage == 'final') {
      final hGoals = _goals.where((g) => g['team'] == 'home').length, aGoals = _goals.where((g) => g['team'] == 'away').length;
      final mismatch = _goals.isNotEmpty && (hGoals != _home || aGoals != _away);
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Οριστική υποβολή'),
          content: SizedBox(
            width: 420,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${widget.match.home} $_home – $_away ${widget.match.away}', style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('Ημίχρονο $_htHome – $_htAway'),
              const SizedBox(height: 12),
              const Text('Το αποτέλεσμα θα εμφανιστεί αμέσως στο site και στη βαθμολογία. Μετά την υποβολή αλλαγές κάνει μόνο η Ένωση.'),
              if (mismatch) ...[
                const SizedBox(height: 12),
                Text('Προσοχή: τα γκολ που έχεις καταγράψει ($hGoals – $aGoals) δεν ταιριάζουν με το σκορ.',
                    style: TextStyle(color: Colors.red.shade700)),
              ],
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Πίσω')),
            FilledButton(style: _compact, onPressed: () => Navigator.pop(context, true), child: const Text('Υποβολή')),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _busy = true);
    try {
      await Repo.submitReport(widget.match.id,
          stage: stage,
          htHome: _htHome,
          htAway: _htAway,
          home: stage == 'final' ? _home : null,
          away: stage == 'final' ? _away : null,
          report: _report);
      if (!mounted) return;
      showMessage(context, stage == 'final' ? 'Υποβλήθηκε το τελικό αποτέλεσμα' : 'Υποβλήθηκε το ημίχρονο');
      if (stage == 'final') Navigator.of(context).pop();
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'Η υποβολή δεν έγινε. Έλεγξε τη σύνδεσή σου.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addEvent({required bool card}) async {
    var team = 'home';
    var color = 'yellow';
    final minute = TextEditingController();
    final player = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(card ? 'Νέα κάρτα' : 'Νέο γκολ'),
          content: SizedBox(
            width: 400,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'home', label: Text(widget.match.home, overflow: TextOverflow.ellipsis)),
                  ButtonSegment(value: 'away', label: Text(widget.match.away, overflow: TextOverflow.ellipsis)),
                ],
                selected: {team},
                onSelectionChanged: (v) => setLocal(() => team = v.first),
              ),
              if (card) ...[
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'yellow', label: Text('Κίτρινη')),
                    ButtonSegment(value: 'red', label: Text('Κόκκινη')),
                  ],
                  selected: {color},
                  onSelectionChanged: (v) => setLocal(() => color = v.first),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: minute,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Λεπτό', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: player,
                decoration: InputDecoration(
                    labelText: card ? 'Ποδοσφαιριστής' : 'Σκόρερ (ή «Αυτογκόλ»)', border: const OutlineInputBorder()),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
            FilledButton(style: _compact, onPressed: () => Navigator.pop(context, true), child: const Text('Προσθήκη')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final e = {
      'team': team,
      'minute': int.tryParse(minute.text.trim()),
      'player': player.text.trim(),
      if (card) 'color': color,
    };
    setState(() {
      if (card) {
        _cards.add(e);
      } else {
        _goals.add(e);
        // Το σκορ ακολουθεί τα γκολ που καταγράφονται.
        if (team == 'home') {
          _home = _goals.where((g) => g['team'] == 'home').length.clamp(_htHome, 99);
        } else {
          _away = _goals.where((g) => g['team'] == 'away').length.clamp(_htAway, 99);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    return Scaffold(
      backgroundColor: AppColors.ground,
      appBar: AppBar(
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        title: const Text('Φύλλο αγώνα'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('${m.union} · ${m.competition} · ${roundLabel(m.matchday)}',
                  style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text([_when(m.kickoff), if (m.venue?.isNotEmpty == true) m.venue!].join(' · '), style: const TextStyle(color: AppColors.muted)),
              if (_locked) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFEAF6EF), borderRadius: BorderRadius.circular(10)),
                  child: const Text('Το φύλλο αγώνα έχει οριστικοποιηθεί. Για διόρθωση επικοινώνησε με την Ένωση.'),
                ),
              ],
              const SizedBox(height: 16),
              _scoreCard('Ημίχρονο', _htHome, _htAway, (h, a) => setState(() {
                    _htHome = h;
                    _htAway = a;
                    if (_home < h) _home = h;
                    if (_away < a) _away = a;
                  })),
              const SizedBox(height: 12),
              _scoreCard('Τελικό', _home, _away, (h, a) => setState(() {
                    _home = h < _htHome ? _htHome : h;
                    _away = a < _htAway ? _htAway : a;
                  })),
              const SizedBox(height: 20),
              _eventsSection('Γκολ', _goals, card: false),
              const SizedBox(height: 20),
              _eventsSection('Κάρτες', _cards, card: true),
              const SizedBox(height: 20),
              Text('Παρατηρήσεις διαιτητή', style: display(17, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextField(
                controller: _notes,
                enabled: !_locked,
                minLines: 3,
                maxLines: 8,
                decoration: const InputDecoration(
                    hintText: 'Επεισόδια, τραυματισμοί, καθυστερήσεις, κατάσταση γηπέδου...', border: OutlineInputBorder(), filled: true),
              ),
              const SizedBox(height: 24),
              if (!_locked)
                Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.end, children: [
                  OutlinedButton.icon(
                    style: _compact,
                    onPressed: _busy ? null : () => _submit('halftime'),
                    icon: const Icon(Icons.timer_outlined),
                    label: const Text('Υποβολή ημιχρόνου'),
                  ),
                  FilledButton.icon(
                    style: _compact,
                    onPressed: _busy ? null : () => _submit('final'),
                    icon: const Icon(Icons.sports_score),
                    label: const Text('Οριστική υποβολή τελικού'),
                  ),
                ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _scoreCard(String title, int h, int a, void Function(int, int) onChanged) {
    Widget stepper(int v, ValueChanged<int> set) => Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton.outlined(onPressed: _locked || v == 0 ? null : () => set(v - 1), icon: const Icon(Icons.remove)),
          SizedBox(width: 48, child: Text('$v', textAlign: TextAlign.center, style: display(28, weight: FontWeight.w800))),
          IconButton.outlined(onPressed: _locked ? null : () => set(v + 1), icon: const Icon(Icons.add)),
        ]);
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Text(title.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: AppColors.muted)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Column(children: [
              Text(widget.match.home, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              stepper(h, (v) => onChanged(v, a)),
            ]),
          ),
          Expanded(
            child: Column(children: [
              Text(widget.match.away, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              stepper(a, (v) => onChanged(h, v)),
            ]),
          ),
        ]),
      ]),
    );
  }

  Widget _eventsSection(String title, List<Map<String, dynamic>> list, {required bool card}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(title, style: display(17, weight: FontWeight.w700))),
          if (!_locked)
            OutlinedButton.icon(
                style: _compact, onPressed: () => _addEvent(card: card), icon: const Icon(Icons.add), label: Text(card ? 'Κάρτα' : 'Γκολ')),
        ]),
        const SizedBox(height: 8),
        if (list.isEmpty) Text(card ? 'Καμία κάρτα.' : 'Δεν έχουν καταγραφεί σκόρερ.', style: const TextStyle(color: AppColors.muted)),
        for (var i = 0; i < list.length; i++)
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(children: [
              SizedBox(width: 44, child: Text(list[i]['minute'] == null ? '–' : "${list[i]['minute']}'", style: const TextStyle(fontWeight: FontWeight.w700))),
              if (card)
                Container(
                  width: 12,
                  height: 16,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                      color: list[i]['color'] == 'red' ? const Color(0xFFD64545) : const Color(0xFFF2C200), borderRadius: BorderRadius.circular(2)),
                )
              else
                const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.sports_soccer, size: 18)),
              Expanded(
                child: Text(
                  '${(list[i]['player'] as String?)?.isNotEmpty == true ? list[i]['player'] : '—'} · '
                  '${list[i]['team'] == 'home' ? widget.match.home : widget.match.away}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!_locked)
                IconButton(
                  tooltip: 'Αφαίρεση',
                  onPressed: () => setState(() => list.removeAt(i)),
                  icon: const Icon(Icons.close, size: 18),
                ),
            ]),
          ),
      ]);
}
