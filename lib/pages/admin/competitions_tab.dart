import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repo.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../auth_layout.dart';

/// Τα κουμπιά του θέματος πιάνουν όλο το πλάτος. Εδώ θέλουμε όσο το κείμενό τους.
const _compact = ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(0, 44)));

const _kindTitle = {'league': 'Πρωτάθλημα', 'cup': 'Κύπελλο', 'youth': 'Υποδομές'};
const _ageGroups = ['Κ8', 'Κ10', 'Κ12', 'Κ14', 'Κ16', 'Παίδες (Κ17)', 'Νέοι (Κ19)'];

/// Καρτέλα «Διοργανώσεις» της Ένωσης.
/// Αρχική: δύο κάρτες (Πρωτάθλημα, Κύπελλο), σεζόν και κανονισμός.
/// Σελίδα διοργάνωσης: σεζόν, κατηγορία, ομάδες, κλήρωση, βαθμολογία, πρόγραμμα, Final Four.
class CompetitionsTab extends StatefulWidget {
  const CompetitionsTab({super.key, required this.unionId});
  final String unionId;
  @override
  State<CompetitionsTab> createState() => _CompetitionsTabState();
}

class _CompetitionsTabState extends State<CompetitionsTab> {
  List<SeasonInfo> _seasons = [];
  List<CompetitionInfo> _comps = [];
  List<ClubLite> _clubs = [];
  List<AdminMatch> _matches = [];
  String? _seasonId;
  String? _view; // null = αρχική, 'league' ή 'cup'
  String? _compId;
  String? _age; // φίλτρο ηλικίας στις Υποδομές
  bool _loading = true;
  String? _error;
  final _regs = TextEditingController();
  bool _regsDirty = false;

  SeasonInfo? get _season => _seasons.where((s) => s.id == _seasonId).firstOrNull;
  SeasonInfo? get _current => _seasons.where((s) => s.isCurrent).firstOrNull;
  List<CompetitionInfo> _ofKind(String kind) => _comps.where((c) => c.kind == kind).toList();
  List<CompetitionInfo> _shown(String kind) => _ofKind(kind).where((c) => _age == null || c.ageGroup == _age).toList()
    ..sort((a, b) {
      final ai = _ageGroups.indexOf(a.ageGroup ?? ''), bi = _ageGroups.indexOf(b.ageGroup ?? '');
      return ai != bi ? ai.compareTo(bi) : a.name.compareTo(b.name);
    });
  CompetitionInfo? get _comp => _comps.where((c) => c.id == _compId).firstOrNull;
  String _clubName(String id) => _clubs.where((c) => c.id == id).firstOrNull?.name ?? '—';

  @override
  void initState() {
    super.initState();
    _load();
    _ensureRefs();
  }

  @override
  void dispose() {
    _regs.dispose();
    super.dispose();
  }

  Future<void> _load({String? season, String? comp}) async {
    setState(() => _loading = true);
    try {
      final seasons = await Repo.seasonInfos(widget.unionId);
      final clubs = await Repo.unionClubs(widget.unionId);
      final sid = season ??
          (seasons.any((s) => s.id == _seasonId) ? _seasonId : null) ??
          seasons.where((s) => s.isCurrent).firstOrNull?.id ??
          seasons.firstOrNull?.id;
      final comps = sid == null ? <CompetitionInfo>[] : await Repo.competitionInfos(sid);
      final ofKind = comps.where((c) => c.kind == _view && (_age == null || c.ageGroup == _age)).toList();
      final cid = (comp != null && ofKind.any((c) => c.id == comp))
          ? comp
          : (ofKind.any((c) => c.id == _compId) ? _compId : ofKind.firstOrNull?.id);
      final matches = cid == null ? <AdminMatch>[] : await Repo.adminMatches(cid);
      if (!mounted) return;
      final seasonChanged = sid != _seasonId;
      setState(() {
        _seasons = seasons;
        _clubs = clubs;
        _seasonId = sid;
        _comps = comps;
        _compId = cid;
        _matches = matches;
        _error = null;
        _loading = false;
        if (!_regsDirty || seasonChanged) {
          _regs.text = _season?.regulations ?? '';
          _regsDirty = false;
        }
      });
      _loadAlerts();
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Δεν φόρτωσαν οι διοργανώσεις.';
        });
      }
    }
  }

  void _open(String? kind) {
    setState(() {
      _view = kind;
      _age = null;
      _compId = kind == null ? null : _ofKind(kind).firstOrNull?.id;
      _matches = [];
    });
    _load(comp: _compId);
  }

  Future<void> _run(Future<void> Function() action, String done, {String? season, String? comp}) async {
    try {
      await action();
      if (mounted) showMessage(context, done);
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.code == '23505' ? 'Υπάρχει ήδη με αυτό το όνομα.' : e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'Η αλλαγή δεν αποθηκεύτηκε.');
    }
    await _load(season: season, comp: comp);
  }

  Future<bool> _confirm(String title, String body, {String ok = 'Ναι, διαγραφή', bool danger = true}) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: SizedBox(width: 420, child: Text(body)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
            FilledButton(
              style: _compact.merge(danger ? FilledButton.styleFrom(backgroundColor: Colors.red.shade700) : null),
              onPressed: () => Navigator.pop(context, true),
              child: Text(ok),
            ),
          ],
        ),
      ) ==
      true;

  // ---------------- Σεζόν ----------------

  static String _suggestSeason(List<SeasonInfo> existing) {
    final now = DateTime.now();
    var y = now.month >= 7 ? now.year : now.year - 1;
    String name(int y) => '$y-${((y + 1) % 100).toString().padLeft(2, '0')}';
    while (existing.any((s) => s.name == name(y))) {
      y++;
    }
    return name(y);
  }

  Future<void> _newSeason() async {
    final name = TextEditingController(text: _suggestSeason(_seasons));
    var current = true;
    final prev = _season;
    var copy = prev != null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Νέα σεζόν'),
          content: SizedBox(
            width: 420,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Όνομα, π.χ. 2026-27', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: current,
                onChanged: (v) => setLocal(() => current = v ?? false),
                title: const Text('Τρέχουσα σεζόν'),
                subtitle: const Text('Αυτή δείχνει πρώτη η δημόσια σελίδα.'),
              ),
              if (prev != null)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: copy,
                  onChanged: (v) => setLocal(() => copy = v ?? false),
                  title: Text('Αντιγραφή από ${prev.name}'),
                  subtitle: const Text('Ίδιες κατηγορίες πρωταθλήματος και κυπέλλου, ομάδες και κανονισμός, χωρίς αγώνες.'),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
            FilledButton(style: _compact, onPressed: () => Navigator.pop(context, true), child: const Text('Δημιουργία')),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    String? newId;
    final prevComps = [..._comps];
    var clubsFor = {for (final c in prevComps) c.name: c.clubIds};
    if (copy && prevComps.any((c) => c.kind == 'league' && !TableZones.fromSettings(c.settings).isEmpty)) {
      final (planned, lines, pending) = await _plannedMoves(prevComps);
      if (!mounted) return;
      if (lines.isNotEmpty) {
        final apply = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Άνοδοι και υποβιβασμοί ${prev!.name}'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (pending > 0) ...[
                    Text('Προσοχή: $pending αγώνες της ${prev.name} δεν έχουν αποτέλεσμα. Οι θέσεις βγαίνουν από τη σημερινή βαθμολογία.',
                        style: TextStyle(color: Colors.red.shade700)),
                    const SizedBox(height: 10),
                  ],
                  const Text('Στη νέα σεζόν οι ομάδες θα μπουν έτσι:'),
                  const SizedBox(height: 8),
                  for (final l in lines) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $l')),
                ]),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Χωρίς μετακινήσεις')),
              FilledButton(style: _compact, onPressed: () => Navigator.pop(context, true), child: const Text('Εφαρμογή')),
            ],
          ),
        );
        if (apply == null) return;
        if (apply) clubsFor = planned;
      }
    }
    try {
      newId = await Repo.createSeason(widget.unionId, name.text.trim(), isCurrent: current);
      if (copy && prev != null) {
        if (prev.regulations?.isNotEmpty == true) await Repo.updateSeason(newId, {'regulations': prev.regulations});
        for (final c in prevComps) {
          final id = await Repo.createCompetition(newId,
              name: c.name, kind: c.kind, category: c.category, ageGroup: c.ageGroup, sortOrder: c.sortOrder);
          if (c.settings.isNotEmpty) await Repo.updateCompetition(id, {'settings': c.settings});
          await Repo.setCompetitionClubs(id, clubsFor[c.name] ?? c.clubIds);
        }
      }
      if (mounted) showMessage(context, 'Δημιουργήθηκε η σεζόν ${name.text.trim()}');
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.code == '23505' ? 'Υπάρχει ήδη σεζόν με αυτό το όνομα.' : e.message);
    }
    await _load(season: newId);
  }

  Future<void> _deleteSeason(SeasonInfo s) async {
    final ok = await _confirm('Διαγραφή σεζόν ${s.name};',
        'Θα διαγραφούν όλες οι κατηγορίες πρωταθλήματος και κυπέλλου, οι αγώνες και ο κανονισμός της σεζόν. Δεν αναιρείται.');
    if (!ok) return;
    setState(() => _seasonId = null);
    await _run(() => Repo.deleteSeason(s.id), 'Διαγράφηκε η σεζόν ${s.name}');
  }

  Widget _seasonDropdown() => SizedBox(
        width: 210,
        child: DropdownButtonFormField<String>(
          key: ValueKey('season-$_seasonId-${_seasons.length}'),
          initialValue: _seasonId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Σεζόν', isDense: true, border: OutlineInputBorder()),
          items: [for (final x in _seasons) DropdownMenuItem(value: x.id, child: Text(x.isCurrent ? '${x.name} (τρέχουσα)' : x.name))],
          onChanged: (v) => _load(season: v),
        ),
      );

  // ---------------- Κατηγορίες ----------------

  Future<void> _newCategory(String kind) async {
    final cup = kind == 'cup', youth = kind == 'youth';
    final count = _ofKind(kind).length;
    const levels = ['Α΄ Κατηγορία', 'Β΄ Κατηγορία', 'Γ΄ Κατηγορία', 'Δ΄ Κατηγορία'];
    final name = TextEditingController(
        text: youth ? '' : (cup ? (count == 0 ? 'Κύπελλο' : '') : (count < levels.length ? levels[count] : '')));
    final group = TextEditingController();
    var age = _age ?? 'Κ12';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(youth ? 'Νέα κατηγορία υποδομών' : (cup ? 'Νέα κατηγορία κυπέλλου' : 'Νέα κατηγορία πρωταθλήματος')),
          content: SizedBox(
            width: 420,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (youth)
                DropdownButtonFormField<String>(
                  initialValue: age,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Ηλικιακή κατηγορία', border: OutlineInputBorder()),
                  items: [for (final a in _ageGroups) DropdownMenuItem(value: a, child: Text(a))],
                  onChanged: (v) => setLocal(() => age = v ?? age),
                )
              else
                TextField(controller: name, decoration: const InputDecoration(labelText: 'Όνομα', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(
                controller: group,
                decoration: InputDecoration(
                  labelText: youth ? 'Όμιλος, π.χ. 1ος Όμιλος ή Όμιλος Άμφισσας' : 'Όμιλος (προαιρετικό), π.χ. 1ος Όμιλος',
                  border: const OutlineInputBorder(),
                ),
              ),
              if (youth) ...[
                const SizedBox(height: 8),
                const Text('Με 6–10 ομάδες ανά όμιλο το πρωτάθλημα κρατά λογικό αριθμό αγωνιστικών.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13)),
              ],
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
            FilledButton(style: _compact, onPressed: () => Navigator.pop(context, true), child: const Text('Δημιουργία')),
          ],
        ),
      ),
    );
    final base = youth ? age.split(' ').first : name.text.trim();
    if (ok != true || base.isEmpty || _seasonId == null) return;
    final g = group.text.trim();
    final full = g.isEmpty ? (youth ? age : base) : '$base – $g';
    try {
      final id = await Repo.createCompetition(_seasonId!,
          name: full, kind: kind, category: g.isEmpty ? null : g, ageGroup: youth ? age : null, sortOrder: count);
      if (cup) await Repo.updateCompetition(id, {'settings': {'final_four': 'top4'}});
      if (mounted) showMessage(context, 'Δημιουργήθηκε: $full');
      await _load(comp: id);
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _deleteCategory(CompetitionInfo c) async {
    final ok = await _confirm('Διαγραφή «${c.name}»;', 'Θα διαγραφούν και όλοι οι αγώνες της. Δεν αναιρείται.');
    if (!ok) return;
    setState(() => _compId = null);
    await _run(() => Repo.deleteCompetition(c.id), 'Διαγράφηκε: ${c.name}');
  }

  Future<void> _editClubs(CompetitionInfo c) async {
    final selected = {...c.clubIds};
    final search = TextEditingController();
    final elsewhere = <String, String>{
      for (final o in _comps.where((o) => o.kind == c.kind && o.id != c.id && (c.kind != 'youth' || o.ageGroup == c.ageGroup)))
        for (final id in o.clubIds) id: o.name,
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setLocal) {
        final q = search.text.trim().toLowerCase();
        final shown = _clubs.where((cl) => q.isEmpty || '${cl.name} ${cl.city ?? ''}'.toLowerCase().contains(q)).toList();
        return AlertDialog(
          title: Text(c.kind == 'youth' ? 'Ακαδημίες: ${c.name}' : 'Ομάδες: ${c.name}'),
          content: SizedBox(
            width: 480,
            height: 480,
            child: Column(children: [
              TextField(
                controller: search,
                onChanged: (_) => setLocal(() {}),
                decoration: const InputDecoration(
                    hintText: 'Αναζήτηση σωματείου', prefixIcon: Icon(Icons.search), isDense: true, border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Text('${selected.length} επιλεγμένες', style: const TextStyle(color: AppColors.muted)),
                const Spacer(),
                TextButton(
                  onPressed: () => setLocal(() => selected.addAll(shown.where((cl) => !elsewhere.containsKey(cl.id)).map((cl) => cl.id))),
                  child: const Text('Επιλογή όλων'),
                ),
                TextButton(onPressed: () => setLocal(selected.clear), child: const Text('Καμία')),
              ]),
              const Divider(height: 1),
              Expanded(
                child: _clubs.isEmpty
                    ? const Center(child: Text('Η Ένωση δεν έχει ακόμα σωματεία.'))
                    : ListView(children: [
                        for (final cl in shown)
                          CheckboxListTile(
                            dense: true,
                            value: selected.contains(cl.id),
                            onChanged: (v) => setLocal(() => v == true ? selected.add(cl.id) : selected.remove(cl.id)),
                            title: Text(cl.name),
                            subtitle: Text([cl.city, if (elsewhere[cl.id] != null) 'ήδη στην ${elsewhere[cl.id]}']
                                .whereType<String>()
                                .join(' · ')),
                          ),
                      ]),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
            FilledButton(style: _compact, onPressed: () => Navigator.pop(context, true), child: const Text('Αποθήκευση')),
          ],
        );
      }),
    );
    if (ok == true) await _run(() => Repo.setCompetitionClubs(c.id, selected), 'Αποθηκεύτηκαν οι ομάδες (${selected.length})');
  }

  // ---------------- Κλήρωση ----------------

  /// Κυκλικό σύστημα (round robin): κάθε ομάδα παίζει μία φορά με κάθε άλλη ανά γύρο.
  static List<Map<String, dynamic>> _roundRobin(List<String> clubIds, {required bool double}) {
    final teams = <String?>[...clubIds]..shuffle(Random());
    if (teams.length.isOdd) teams.add(null); // ρεπό
    final n = teams.length;
    final firstLeg = <Map<String, dynamic>>[];
    var list = [...teams];
    for (var r = 0; r < n - 1; r++) {
      for (var i = 0; i < n ~/ 2; i++) {
        final a = list[i], b = list[n - 1 - i];
        if (a == null || b == null) continue;
        final aHome = i == 0 ? r.isEven : (i + r).isEven;
        firstLeg.add({'matchday': r + 1, 'home_club_id': aHome ? a : b, 'away_club_id': aHome ? b : a, 'stage': 'league'});
      }
      list = [list.first, list.last, ...list.sublist(1, n - 1)];
    }
    if (!double) return firstLeg;
    return [
      ...firstLeg,
      for (final m in firstLeg)
        {'matchday': (m['matchday'] as int) + n - 1, 'home_club_id': m['away_club_id'], 'away_club_id': m['home_club_id'], 'stage': 'league'},
    ];
  }

  Future<void> _draw(CompetitionInfo c) async {
    if (c.clubIds.length < 2) {
      showMessage(context, 'Βάλε πρώτα τουλάχιστον 2 ομάδες.');
      return;
    }
    var double = !c.isCup;
    final existing = _matches.length;
    final played = _matches.where((m) => m.finished).length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) {
          final n = c.clubIds.length + (c.clubIds.length.isOdd ? 1 : 0);
          final rounds = (n - 1) * (double ? 2 : 1);
          return AlertDialog(
            title: Text('Κλήρωση: ${c.name}'),
            content: SizedBox(
              width: 440,
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${c.clubIds.length} ομάδες. Η σειρά των αγώνων βγαίνει τυχαία.'),
                const SizedBox(height: 8),
                RadioGroup<bool>(
                  groupValue: double,
                  onChanged: (v) => setLocal(() => double = v ?? double),
                  child: const Column(children: [
                    RadioListTile<bool>(contentPadding: EdgeInsets.zero, value: true, title: Text('Διπλός γύρος (εντός και εκτός)')),
                    RadioListTile<bool>(contentPadding: EdgeInsets.zero, value: false, title: Text('Μονός γύρος')),
                  ]),
                ),
                Text('$rounds αγωνιστικές${c.clubIds.length.isOdd ? ', με μία ομάδα σε ρεπό κάθε αγωνιστική' : ''}.',
                    style: const TextStyle(color: AppColors.muted)),
                if (existing > 0) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Υπάρχει ήδη πρόγραμμα με $existing αγώνες${played > 0 ? ', $played με αποτέλεσμα' : ''}. Η νέα κλήρωση το αντικαθιστά.',
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                ],
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
              FilledButton(style: _compact, onPressed: () => Navigator.pop(context, true), child: const Text('Κλήρωση')),
            ],
          );
        },
      ),
    );
    if (ok != true) return;
    final rows = _roundRobin(c.clubIds.toList(), double: double);
    await _run(() => Repo.replaceMatches(c.id, stages: const ['league', 'semi', 'final'], rows: rows),
        'Έγινε η κλήρωση: ${rows.length} αγώνες', comp: c.id);
  }

  // ---------------- Βαθμολογία ----------------

  List<_Row> _table(CompetitionInfo c) => _computeTable(c.clubIds, _matches, _clubName, TableZones.fromSettings(c.settings).tiebreak);

  static List<_Row> _computeTable(Set<String> clubIds, List<AdminMatch> matches, String Function(String) clubName, String tiebreak) {
    final rows = {for (final id in clubIds) id: _Row(id, clubName(id))};
    for (final m in matches.where((m) => m.stage == 'league' && m.finished)) {
      rows.putIfAbsent(m.homeId, () => _Row(m.homeId, m.home)).add(m.homeScore!, m.awayScore!);
      rows.putIfAbsent(m.awayId, () => _Row(m.awayId, m.away)).add(m.awayScore!, m.homeScore!);
    }
    final finished = matches.where((m) => m.stage == 'league' && m.finished);
    return sortStandings(
      rows.values.toList(),
      key: (r) => r.id,
      name: (r) => r.name,
      pts: (r) => r.pts,
      gd: (r) => r.gd,
      gf: (r) => r.gf,
      results: [for (final m in finished) (m.homeId, m.awayId, m.homeScore!, m.awayScore!)],
      tiebreak: tiebreak,
    );
  }

  // ---------------- Άνοδος / υποβιβασμός ----------------

  static const _external = 'Γ΄ Εθνική';

  Future<void> _zonesSettings(CompetitionInfo c) async {
    final z = TableZones.fromSettings(c.settings);
    final others = _ofKind(c.kind).where((o) => o.id != c.id).map((o) => o.name).toSet().toList()..sort();
    final upTargets = {...others, _external}.toList();
    var promote = z.promote, relegate = z.relegate;
    String? promoteTo = upTargets.contains(z.promoteTo) ? z.promoteTo : null;
    String? relegateTo = others.contains(z.relegateTo) ? z.relegateTo : null;
    final barrage = TextEditingController(text: z.barrage.join(', '));
    final note = TextEditingController(text: z.barrageNote ?? '');
    var tiebreak = z.tiebreak;
    final n = c.clubIds.length;
    Widget counter(String label, int value, ValueChanged<int> onChanged) => SizedBox(
          width: 150,
          child: DropdownButtonFormField<int>(
            initialValue: value,
            decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
            items: [for (var i = 0; i <= 4; i++) DropdownMenuItem(value: i, child: Text(i == 0 ? 'Κανένας' : '$i'))],
            onChanged: (v) => onChanged(v ?? 0),
          ),
        );
    Widget target(String label, String? value, List<String> options, ValueChanged<String?> onChanged) => Expanded(
          child: DropdownButtonFormField<String?>(
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('—')),
              for (final o in options) DropdownMenuItem<String?>(value: o, child: Text(o)),
            ],
            onChanged: onChanged,
          ),
        );
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text('Κανόνες βαθμολογίας: ${c.name}'),
          content: SizedBox(
            width: 520,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Όπως ορίζει ο κανονισμός της Ένωσης. Φαίνεται με χρώματα στη βαθμολογία και εφαρμόζεται όταν φτιάχνεις την επόμενη σεζόν.',
                  style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 16),
              Row(children: [
                counter('Ανεβαίνουν', promote, (v) => setLocal(() => promote = v)),
                const SizedBox(width: 10),
                target('Πού ανεβαίνουν', promoteTo, upTargets, (v) => setLocal(() => promoteTo = v)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                counter('Πέφτουν', relegate, (v) => setLocal(() => relegate = v)),
                const SizedBox(width: 10),
                target('Πού πέφτουν', relegateTo, others, (v) => setLocal(() => relegateTo = v)),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: barrage,
                decoration: const InputDecoration(labelText: 'Θέσεις μπαράζ (προαιρετικό), π.χ. 3', border: OutlineInputBorder(), isDense: true),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: note,
                decoration: const InputDecoration(
                    labelText: 'Περιγραφή μπαράζ, π.χ. Μπαράζ ανόδου με τον 10ο της Α΄', border: OutlineInputBorder(), isDense: true),
              ),
              const SizedBox(height: 16),
              const Text('Σε ισοβαθμία μετράει πρώτα:', style: TextStyle(fontWeight: FontWeight.w700)),
              RadioGroup<String>(
                groupValue: tiebreak,
                onChanged: (v) => setLocal(() => tiebreak = v ?? tiebreak),
                child: Column(children: [
                  for (final e in tiebreakLabels.entries)
                    RadioListTile<String>(contentPadding: EdgeInsets.zero, dense: true, value: e.key, title: Text(e.value)),
                ]),
              ),
              if (promote + relegate > n && n > 0) ...[
                const SizedBox(height: 8),
                Text('Η κατηγορία έχει μόνο $n ομάδες.', style: TextStyle(color: Colors.red.shade700)),
              ],
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
            FilledButton(style: _compact, onPressed: () => Navigator.pop(context, true), child: const Text('Αποθήκευση')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final positions = [
      for (final p in barrage.text.split(RegExp(r'[^0-9]+')))
        if (int.tryParse(p) case final v? when v > 0) v,
    ];
    final settings = {
      ...c.settings,
      'promote_count': promote,
      'promote_to': promote > 0 ? promoteTo : null,
      'relegate_count': relegate,
      'relegate_to': relegate > 0 ? relegateTo : null,
      'barrage_positions': positions,
      'barrage_note': note.text.trim().isEmpty ? null : note.text.trim(),
      'tiebreak': tiebreak,
    }..removeWhere((_, v) => v == null);
    await _run(() => Repo.updateCompetition(c.id, {'settings': settings}), 'Αποθηκεύτηκαν οι κανόνες βαθμολογίας', comp: c.id);
  }

  /// Μετακινήσεις ομάδων για τη νέα σεζόν, από τις τελικές βαθμολογίες της προηγούμενης.
  /// Επιστρέφει: όνομα κατηγορίας -> ομάδες της νέας σεζόν, και τις γραμμές για επιβεβαίωση.
  Future<(Map<String, Set<String>>, List<String>, int)> _plannedMoves(List<CompetitionInfo> comps) async {
    final byName = {for (final c in comps) c.name: {...c.clubIds}};
    final lines = <String>[];
    var pending = 0;
    final moves = <(String, String, String?)>[]; // (club, από, προς ή null = φεύγει)
    for (final c in comps.where((c) => c.kind == 'league')) {
      final z = TableZones.fromSettings(c.settings);
      if (z.isEmpty) continue;
      final ms = await Repo.adminMatches(c.id);
      pending += ms.where((m) => m.stage == 'league' && !m.finished).length;
      final table = _computeTable(c.clubIds, ms, _clubName, z.tiebreak);
      final n = table.length;
      for (var i = 0; i < n; i++) {
        final zone = z.zoneAt(i, n);
        if (zone == 'up' && z.promoteTo != null) moves.add((table[i].id, c.name, byName.containsKey(z.promoteTo) ? z.promoteTo : null));
        if (zone == 'down' && z.relegateTo != null && byName.containsKey(z.relegateTo)) moves.add((table[i].id, c.name, z.relegateTo));
      }
      for (final (club, _, to) in moves.where((m) => m.$2 == c.name)) {
        final pos = table.indexWhere((r) => r.id == club) + 1;
        lines.add('${_clubName(club)} ($posος ${c.name}) → ${to ?? (z.promoteTo ?? 'εκτός Ένωσης')}');
      }
    }
    for (final (club, from, to) in moves) {
      byName[from]!.remove(club);
      if (to != null) byName[to]!.add(club);
    }
    return (byName, lines, pending);
  }

  // ---------------- Final Four (κύπελλο) ----------------

  Future<void> _finalFourSettings(CompetitionInfo c) async {
    var mode = (c.settings['final_four'] as String?) ?? 'top4';
    String? extra = c.settings['extra_club_id'] as String?;
    final candidates = _clubs.where((cl) => !c.clubIds.contains(cl.id)).toList();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Final Four'),
          content: SizedBox(
            width: 460,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Μετά τη league phase, ποιοι παίζουν στο Final Four; Ορίζεται από τον κανονισμό της Ένωσης.',
                  style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 8),
              RadioGroup<String>(
                groupValue: mode,
                onChanged: (v) => setLocal(() => mode = v ?? mode),
                child: const Column(children: [
                  RadioListTile<String>(contentPadding: EdgeInsets.zero, value: 'top4', title: Text('Οι 4 πρώτοι της βαθμολογίας')),
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    value: 'top3_plus_one',
                    title: Text('Οι 3 πρώτοι και μία ομάδα από έξω'),
                    subtitle: Text('Π.χ. η ομάδα της Ένωσης που παίζει στη Γ΄ Εθνική'),
                  ),
                ]),
              ),
              if (mode == 'top3_plus_one')
                DropdownButtonFormField<String>(
                  initialValue: candidates.any((cl) => cl.id == extra) ? extra : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: '4η ομάδα', border: OutlineInputBorder()),
                  items: [for (final cl in candidates) DropdownMenuItem(value: cl.id, child: Text(cl.name))],
                  onChanged: (v) => setLocal(() => extra = v),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
            FilledButton(style: _compact, onPressed: () => Navigator.pop(context, true), child: const Text('Αποθήκευση')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    if (mode == 'top3_plus_one' && extra == null) {
      if (mounted) showMessage(context, 'Διάλεξε την 4η ομάδα.');
      return;
    }
    final settings = {...c.settings, 'final_four': mode}..remove('extra_club_id');
    if (mode == 'top3_plus_one') settings['extra_club_id'] = extra;
    await _run(() => Repo.updateCompetition(c.id, {'settings': settings}), 'Αποθηκεύτηκαν οι ρυθμίσεις Final Four', comp: c.id);
  }

  Future<void> _makeSemis(CompetitionInfo c) async {
    final league = _matches.where((m) => m.stage == 'league').toList();
    final table = _table(c);
    final mode = (c.settings['final_four'] as String?) ?? 'top4';
    final extra = c.settings['extra_club_id'] as String?;
    if (mode == 'top3_plus_one' && extra == null) {
      showMessage(context, 'Όρισε πρώτα την 4η ομάδα στις ρυθμίσεις Final Four.');
      return;
    }
    if (table.length < (mode == 'top4' ? 4 : 3)) {
      showMessage(context, 'Δεν υπάρχουν αρκετές ομάδες για Final Four.');
      return;
    }
    final pending = league.where((m) => !m.finished).length;
    final seeds = mode == 'top4' ? table.take(4).map((r) => r.id).toList() : [...table.take(3).map((r) => r.id), extra!];
    final names = [for (final id in seeds) _clubName(id)];
    final ok = await _confirm(
      'Δημιουργία ημιτελικών',
      '${names[0]} – ${names[3]}\n${names[1]} – ${names[2]}'
          '${pending > 0 ? '\n\nΠροσοχή: $pending αγώνες της league phase δεν έχουν ακόμα αποτέλεσμα. Οι ημιτελικοί βγαίνουν με τη σημερινή βαθμολογία.' : ''}',
      ok: 'Δημιουργία',
      danger: false,
    );
    if (!ok) return;
    await _run(
      () => Repo.replaceMatches(c.id, stages: const ['semi', 'final'], rows: [
        {'matchday': semiMatchday, 'stage': 'semi', 'home_club_id': seeds[0], 'away_club_id': seeds[3]},
        {'matchday': semiMatchday, 'stage': 'semi', 'home_club_id': seeds[1], 'away_club_id': seeds[2]},
      ]),
      'Δημιουργήθηκαν οι ημιτελικοί',
      comp: c.id,
    );
  }

  Future<void> _makeFinal(CompetitionInfo c) async {
    final semis = _matches.where((m) => m.stage == 'semi').toList();
    if (semis.length != 2) return;
    final winners = <String?>[
      for (final m in semis)
        !m.finished || m.homeScore == m.awayScore ? null : (m.homeScore! > m.awayScore! ? m.homeId : m.awayId),
    ];
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Δημιουργία τελικού'),
          content: SizedBox(
            width: 440,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Ποιος προκρίθηκε από κάθε ημιτελικό; Σε ισοπαλία, π.χ. στα πέναλτι, διάλεξε εσύ.',
                  style: TextStyle(color: AppColors.muted)),
              for (var i = 0; i < 2; i++) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: winners[i],
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: '${semis[i].home} – ${semis[i].away}'
                        '${semis[i].finished ? ' (${semis[i].homeScore}-${semis[i].awayScore})' : ''}',
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem(value: semis[i].homeId, child: Text(semis[i].home)),
                    DropdownMenuItem(value: semis[i].awayId, child: Text(semis[i].away)),
                  ],
                  onChanged: (v) => setLocal(() => winners[i] = v),
                ),
              ],
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
            FilledButton(style: _compact, onPressed: () => Navigator.pop(context, true), child: const Text('Δημιουργία')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    if (winners.contains(null)) {
      if (mounted) showMessage(context, 'Διάλεξε νικητή και στους δύο ημιτελικούς.');
      return;
    }
    await _run(
      () => Repo.replaceMatches(c.id, stages: const ['final'], rows: [
        {'matchday': finalMatchday, 'stage': 'final', 'home_club_id': winners[0], 'away_club_id': winners[1]},
      ]),
      'Δημιουργήθηκε ο τελικός',
      comp: c.id,
    );
  }

  // ---------------- Εμφάνιση ----------------

  @override
  Widget build(BuildContext context) {
    if (_loading && _seasons.isEmpty && _error == null) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Text(_error!, style: TextStyle(color: Colors.red.shade700)));
    return Stack(children: [
      SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _view == null ? _hub() : _detail(_view!),
            ),
          ),
        ),
      ),
      if (_loading) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 2)),
    ]);
  }

  List<Widget> _hub() {
    final s = _season;
    return [
      Text('Διοργανώσεις', style: display(26, weight: FontWeight.w700)),
      const SizedBox(height: 4),
      const Text('Διάλεξε πρωτάθλημα ή κύπελλο για να φτιάξεις κατηγορίες, να βάλεις ομάδες και να κάνεις την κλήρωση.',
          style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (_seasons.isNotEmpty) _seasonDropdown(),
        FilledButton.icon(style: _compact, onPressed: _newSeason, icon: const Icon(Icons.add), label: const Text('Νέα σεζόν')),
        if (s != null && !s.isCurrent)
          OutlinedButton(
            style: _compact,
            onPressed: () => _run(() => Repo.updateSeason(s.id, {'is_current': true}), 'Η ${s.name} είναι τώρα η τρέχουσα σεζόν'),
            child: const Text('Ορισμός ως τρέχουσα'),
          ),
        if (s != null)
          IconButton(tooltip: 'Διαγραφή σεζόν', onPressed: () => _deleteSeason(s), icon: Icon(Icons.delete_outline, color: Colors.red.shade700)),
      ]),
      const SizedBox(height: 20),
      if (s == null)
        const Text('Δεν υπάρχει ακόμα σεζόν. Πάτα «Νέα σεζόν» για να ξεκινήσεις.', style: TextStyle(color: AppColors.muted))
      else ...[
        LayoutBuilder(builder: (context, box) {
          final cards = [
            _bigCard('league', Icons.leaderboard_outlined, 'Κατηγορίες ανδρών, ομάδες, κλήρωση και βαθμολογία.'),
            _bigCard('cup', Icons.emoji_events_outlined, 'League phase σαν πρωτάθλημα και Final Four με τους πρώτους.'),
            _bigCard('youth', Icons.child_care_outlined, 'Ακαδημίες ανά ηλικία (Κ8 έως Νέοι) και ομίλους.'),
          ];
          return box.maxWidth >= 900
              ? IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(width: 16),
                      Expanded(child: cards[i]),
                    ],
                  ]),
                )
              : Column(children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    cards[i],
                  ],
                ]);
        }),
        const SizedBox(height: 32),
        _refereesSection(),
        const SizedBox(height: 32),
        Text('Κανονισμός / Καταστατικό σεζόν ${s.name}', style: display(18, weight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('Η προκήρυξη της σεζόν: σύστημα διεξαγωγής, άνοδοι-υποβιβασμοί, Final Four κυπέλλου, κανόνες ηλικιών, πειθαρχικά κ.λπ.',
            style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            TextField(
              controller: _regs,
              minLines: 8,
              maxLines: 30,
              onChanged: (_) => setState(() => _regsDirty = true),
              decoration: const InputDecoration(hintText: 'Γράψε ή επικόλλησε εδώ τον κανονισμό...', border: InputBorder.none),
            ),
            FilledButton(
              style: _compact,
              onPressed: _regsDirty
                  ? () => _run(() async {
                        await Repo.updateSeason(s.id, {'regulations': _regs.text.trim().isEmpty ? null : _regs.text.trim()});
                        _regsDirty = false;
                      }, 'Αποθηκεύτηκε ο κανονισμός')
                  : null,
              child: const Text('Αποθήκευση κανονισμού'),
            ),
          ]),
        ),
      ],
    ];
  }

  Widget _bigCard(String kind, IconData icon, String text) {
    final list = _ofKind(kind);
    final teams = list.fold<int>(0, (n, c) => n + c.clubIds.length);
    return Material(
      color: AppColors.brand,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _open(kind),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, color: AppColors.accent, size: 34),
                const SizedBox(height: 14),
                Text(_kindTitle[kind]!, style: display(26, weight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 6),
                Text(text, style: const TextStyle(color: Color(0xCCFFFFFF))),
                const SizedBox(height: 14),
                Text(
                  list.isEmpty
                      ? 'Καμία κατηγορία ακόμα'
                      : '${list.length} ${list.length == 1 ? 'κατηγορία' : 'κατηγορίες'} · $teams ${kind == 'youth' ? 'ακαδημίες' : 'ομάδες'}',
                  style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700),
                ),
              ]),
            ),
            const Icon(Icons.chevron_right, color: Colors.white, size: 32),
          ]),
        ),
      ),
    );
  }

  List<Widget> _detail(String kind) {
    final s = _season;
    final cur = _current;
    final list = _shown(kind);
    final ages = {for (final x in _ofKind(kind)) x.ageGroup}.whereType<String>().toList()
      ..sort((a, b) => _ageGroups.indexOf(a).compareTo(_ageGroups.indexOf(b)));
    final c = _comp;
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(onPressed: () => _open(null), icon: const Icon(Icons.arrow_back), label: const Text('Διοργανώσεις')),
      ),
      Text(_kindTitle[kind]!, style: display(28, weight: FontWeight.w800)),
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (cur != null)
          FilledButton.icon(
            style: _compact,
            onPressed: cur.id == _seasonId ? null : () => _load(season: cur.id),
            icon: const Icon(Icons.today_outlined),
            label: Text('Τρέχουσα σεζόν (${cur.name})'),
          ),
        if (_seasons.isNotEmpty) _seasonDropdown(),
        if (kind == 'youth' && ages.isNotEmpty)
          SizedBox(
            width: 170,
            child: DropdownButtonFormField<String?>(
              key: ValueKey('age-$_age-${ages.length}'),
              initialValue: _age,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Ηλικία', isDense: true, border: OutlineInputBorder()),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('Όλες')),
                for (final a in ages) DropdownMenuItem<String?>(value: a, child: Text(a)),
              ],
              onChanged: (v) {
                setState(() => _age = v);
                _load();
              },
            ),
          ),
        if (list.isNotEmpty)
          SizedBox(
            width: 260,
            child: DropdownButtonFormField<String>(
              key: ValueKey('comp-$_compId-${list.length}'),
              initialValue: _compId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Κατηγορία', isDense: true, border: OutlineInputBorder()),
              items: [for (final x in list) DropdownMenuItem(value: x.id, child: Text(x.name, overflow: TextOverflow.ellipsis))],
              onChanged: (v) => _load(comp: v),
            ),
          ),
        if (s != null)
          OutlinedButton.icon(style: _compact, onPressed: () => _newCategory(kind), icon: const Icon(Icons.add), label: const Text('Νέα κατηγορία')),
      ]),
      const SizedBox(height: 20),
      if (s == null)
        const Text('Φτιάξε πρώτα μια σεζόν από τις Διοργανώσεις.', style: TextStyle(color: AppColors.muted))
      else if (c == null)
        Text(
            'Δεν υπάρχει ακόμα κατηγορία ${switch (kind) { 'cup' => 'κυπέλλου', 'youth' => 'υποδομών', _ => 'πρωταθλήματος' }} στη σεζόν ${s.name}. Πάτα «Νέα κατηγορία».',
            style: const TextStyle(color: AppColors.muted))
      else
        ..._competition(c),
    ];
  }

  List<Widget> _competition(CompetitionInfo c) {
    final league = _matches.where((m) => m.stage == 'league').toList();
    final semis = _matches.where((m) => m.stage == 'semi').toList();
    final fin = _matches.where((m) => m.stage == 'final').toList();
    final table = _table(c);
    final ffMode = (c.settings['final_four'] as String?) ?? 'top4';
    final extraId = c.settings['extra_club_id'] as String?;
    final zones = TableZones.fromSettings(c.settings);
    return [
      AppCard(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.name, style: display(20, weight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                [
                  c.clubIds.isEmpty ? 'Δεν έχουν μπει ομάδες' : '${c.clubIds.length} ${c.kind == 'youth' ? 'ακαδημίες' : 'ομάδες'}',
                  league.isEmpty ? 'χωρίς κλήρωση' : '${league.map((m) => m.matchday).toSet().length} αγωνιστικές',
                ].join(' · '),
                style: const TextStyle(color: AppColors.muted),
              ),
              if (c.kind == 'league' && !zones.isEmpty) ...[
                const SizedBox(height: 4),
                Text(zones.summary(), style: const TextStyle(fontSize: 13)),
                Text('Ισοβαθμία: ${zones.tiebreak == 'h2h' ? 'πρώτα οι μεταξύ τους αγώνες' : 'πρώτα η διαφορά τερμάτων'}',
                    style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ]),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (c.kind == 'league')
                OutlinedButton.icon(
                    style: _compact, onPressed: () => _zonesSettings(c), icon: const Icon(Icons.swap_vert), label: const Text('Κανόνες βαθμολογίας')),
              OutlinedButton.icon(style: _compact, onPressed: () => _editClubs(c), icon: const Icon(Icons.groups_outlined), label: Text(c.kind == 'youth' ? 'Ακαδημίες' : 'Ομάδες')),
              FilledButton.icon(style: _compact, onPressed: () => _draw(c), icon: const Icon(Icons.shuffle), label: const Text('Κλήρωση')),
              IconButton(
                  tooltip: 'Διαγραφή κατηγορίας', onPressed: () => _deleteCategory(c), icon: Icon(Icons.delete_outline, color: Colors.red.shade700)),
            ]),
          ],
        ),
      ),
      if (c.isCup) ...[
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Final Four', style: display(18, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    ffMode == 'top4'
                        ? 'Οι 4 πρώτοι της league phase'
                        : 'Οι 3 πρώτοι και ${extraId == null ? 'μία ομάδα από έξω (δεν έχει οριστεί)' : _clubName(extraId)}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ]),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton(style: _compact, onPressed: () => _finalFourSettings(c), child: const Text('Ρυθμίσεις')),
                  if (league.isNotEmpty)
                    FilledButton(
                        style: _compact, onPressed: () => _makeSemis(c), child: Text(semis.isEmpty ? 'Δημιουργία ημιτελικών' : 'Νέοι ημιτελικοί')),
                  if (semis.length == 2)
                    FilledButton(style: _compact, onPressed: () => _makeFinal(c), child: Text(fin.isEmpty ? 'Δημιουργία τελικού' : 'Νέος τελικός')),
                ]),
              ],
            ),
            if (semis.isNotEmpty) ...[
              const SizedBox(height: 12),
              _roundBlock(roundLabel(semiMatchday), semis),
            ],
            if (fin.isNotEmpty) ...[
              const SizedBox(height: 8),
              _roundBlock(roundLabel(finalMatchday), fin),
            ],
          ]),
        ),
      ],
      const SizedBox(height: 24),
      Text(c.isCup ? 'Βαθμολογία league phase' : 'Βαθμολογία', style: display(18, weight: FontWeight.w700)),
      const SizedBox(height: 10),
      if (table.isEmpty)
        const Text('Βάλε ομάδες για να εμφανιστεί η βαθμολογία.', style: TextStyle(color: AppColors.muted))
      else
        AppCard(
            padding: EdgeInsets.zero,
            child: _StandingsTable(rows: table, highlight: c.isCup ? (ffMode == 'top4' ? 4 : 3) : 0, zones: c.isCup ? null : zones)),
      if (!c.isCup && !zones.isEmpty) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 16, runSpacing: 6, children: [
          for (final (z, text) in zones.legend())
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 12, height: 12, decoration: BoxDecoration(color: zoneColors[z], borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 6),
              Text(text, style: const TextStyle(fontSize: 13)),
            ]),
        ]),
      ],
      const SizedBox(height: 24),
      Text('Πρόγραμμα', style: display(18, weight: FontWeight.w700)),
      const SizedBox(height: 10),
      if (league.isEmpty)
        const Text('Δεν έχει γίνει ακόμα κλήρωση. Πάτα «Κλήρωση» για να βγει αυτόματα το πρόγραμμα.', style: TextStyle(color: AppColors.muted))
      else
        for (final md in (league.map((m) => m.matchday).toSet().toList()..sort()))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _roundBlock(roundLabel(md), league.where((m) => m.matchday == md).toList(), collapsible: true),
          ),
    ];
  }

  int _deadline = 3;
  List<(AdminMatch, String, String)> _alerts = [];

  Future<void> _loadAlerts() async {
    final cur = _current;
    if (cur == null) return;
    try {
      final d = await Repo.refereeDeadline(widget.unionId);
      final list = await Repo.unassignedMatches(cur.id, DateTime.now().add(Duration(days: d + 7)));
      if (mounted) {
        setState(() {
          _deadline = d;
          _alerts = list;
        });
      }
    } catch (_) {}
  }

  bool _overdue(AdminMatch m) => m.kickoff != null && m.kickoff!.isBefore(DateTime.now().add(Duration(days: _deadline)));

  Widget _refereesSection() {
    final urgent = _alerts.where((a) => _overdue(a.$1)).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Ορισμοί διαιτησίας', style: display(18, weight: FontWeight.w700)),
      const SizedBox(height: 4),
      const Text('Οι διαιτητές ορίζονται ανά αγωνιστική, από το Πρόγραμμα κάθε διοργάνωσης («Ορισμοί διαιτησίας»).',
          style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 10),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            const Text('Προθεσμία ορισμού:', style: TextStyle(fontWeight: FontWeight.w600)),
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<int>(
                key: ValueKey('dl-$_deadline'),
                initialValue: _deadline,
                isDense: true,
                decoration: const InputDecoration(isDense: true),
                items: [
                  for (final d in [1, 2, 3, 4, 5, 7, 10, 14])
                    DropdownMenuItem(value: d, child: Text(d == 1 ? '1 ημέρα πριν' : '$d ημέρες πριν')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  _run(() => Repo.setRefereeDeadline(widget.unionId, v), 'Η προθεσμία ορίστηκε σε $v ημέρες.');
                },
              ),
            ),
          ]),
          const SizedBox(height: 14),
          if (_alerts.isEmpty)
            Row(children: [
              Icon(Icons.check_circle_outline, color: zoneColors['up'], size: 20),
              const SizedBox(width: 8),
              Expanded(
                  child: Text('Όλοι οι αγώνες των επόμενων ${_deadline + 7} ημερών έχουν διαιτητή και βοηθούς.',
                      style: const TextStyle(color: AppColors.muted))),
            ])
          else ...[
            Row(children: [
              Icon(Icons.warning_amber_rounded, color: urgent > 0 ? zoneColors['down'] : zoneColors['barrage'], size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                    urgent > 0
                        ? '$urgent ${urgent == 1 ? 'αγώνας είναι' : 'αγώνες είναι'} μέσα στην προθεσμία χωρίς πλήρη τριάδα διαιτησίας'
                        : '${_alerts.length} ${_alerts.length == 1 ? 'αγώνας' : 'αγώνες'} των επόμενων ημερών χωρίς πλήρη τριάδα διαιτησίας',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 8),
            for (final (m, _, compName) in _alerts.take(12))
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _editMatch(m),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  child: Row(children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: _overdue(m) ? zoneColors['down'] : zoneColors['barrage'], shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                        width: 150,
                        child: Text('${dayLabel(m.kickoff!)} ${hhmm(m.kickoff!)}', style: const TextStyle(fontSize: 13, color: AppColors.muted))),
                    Expanded(child: Text('${m.home} - ${m.away}', overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 8),
                    Text('$compName · ${roundLabel(m.matchday)}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ]),
                ),
              ),
            if (_alerts.length > 12)
              Text('και άλλοι ${_alerts.length - 12}…', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          ],
        ]),
      ),
    ]);
  }

  /// Ορισμοί τριάδων διαιτησίας για όλη την αγωνιστική, με αυτόματη πρόταση.
  Future<void> _assignRound(String title, List<AdminMatch> ms) async {
    await _ensureRefs();
    final sid = _seasonId;
    if (!mounted || sid == null) return;
    final refs = _refs ?? [];
    if (refs.length < 3) {
      showMessage(context, 'Χρειάζονται τουλάχιστον 3 εγκεκριμένοι διαιτητές στην Ένωση.');
      return;
    }
    List<RefAssignment> history;
    try {
      history = await Repo.seasonAssignments(sid);
    } catch (_) {
      if (mounted) showMessage(context, 'Δεν φόρτωσαν οι ορισμοί της σεζόν.');
      return;
    }
    if (!mounted) return;
    final open = ms.where((m) => !m.finished && m.reportStatus == 'none').toList();
    final pick = {for (final m in open) m.id: List<String?>.of(m.crew)};
    final kick = {for (final m in open) m.id: m.kickoff};
    final load = <String, int>{};
    for (final h in history) {
      load[h.refereeId] = (load[h.refereeId] ?? 0) + 1;
    }
    String dayOf(String id) {
      final k = kick[id];
      return k == null ? 'round' : '${k.year}-${k.month}-${k.day}';
    }

    // Κάποιος της τριάδας έχει κι άλλον αγώνα την ίδια μέρα (σε αυτή ή σε άλλη διοργάνωση).
    String? clash(String matchId) {
      final day = dayOf(matchId);
      final names = <String>[];
      for (final r in pick[matchId]!.whereType<String>()) {
        final inRound = pick.entries.any((e) => e.key != matchId && e.value.contains(r) && dayOf(e.key) == day);
        final elsewhere = day != 'round' &&
            history.any((h) =>
                h.refereeId == r && !pick.containsKey(h.matchId) && h.kickoff != null &&
                '${h.kickoff!.year}-${h.kickoff!.month}-${h.kickoff!.day}' == day);
        if (inRound || elsewhere) names.add(_refName(r));
      }
      return names.isEmpty ? null : '${names.join(', ')}: κι άλλος αγώνας την ίδια μέρα';
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        Widget crewBox(AdminMatch m, int role) => DropdownButtonFormField<String?>(
              key: ValueKey('${m.id}-$role-${pick[m.id]![role]}'),
              initialValue: pick[m.id]![role],
              isExpanded: true,
              isDense: true,
              decoration: InputDecoration(isDense: true, labelText: crewRoles[role]),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('—')),
                for (final r in refs)
                  DropdownMenuItem<String?>(
                    value: r.$1,
                    enabled: !pick[m.id]!.asMap().entries.any((e) => e.key != role && e.value == r.$1),
                    child: Text('${r.$2} (${load[r.$1] ?? 0})', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setD(() => pick[m.id]![role] = v),
            );
        return AlertDialog(
          title: Text('Ορισμοί διαιτησίας · $title'),
          content: SizedBox(
            width: 820,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Wrap(spacing: 10, runSpacing: 8, children: [
                  FilledButton.icon(
                    style: _compact,
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: const Text('Αυτόματη πρόταση'),
                    onPressed: () => setD(() {
                      final sug = suggestCrews(
                        round: [for (final m in open) _withKickoff(m, kick[m.id])],
                        current: pick,
                        referees: [for (final r in refs) r.$1],
                        history: history,
                      );
                      pick.addAll(sug);
                      if (open.any((m) => pick[m.id]!.contains(null)) && ctx.mounted) {
                        showMessage(ctx, 'Δεν φτάνουν οι διαιτητές για πλήρεις τριάδες σε όλους τους αγώνες της ίδιας μέρας.');
                      }
                    }),
                  ),
                  OutlinedButton.icon(
                    style: _compact,
                    icon: const Icon(Icons.event_outlined),
                    label: const Text('Ημέρα & ώρα για όλους'),
                    onPressed: () async {
                      final base = open.map((m) => kick[m.id]).whereType<DateTime>().firstOrNull ?? DateTime.now();
                      final d = await showDatePicker(context: ctx, initialDate: base, firstDate: DateTime(2020), lastDate: DateTime(2035));
                      if (d == null || !ctx.mounted) return;
                      final t = await showTimePicker(
                          context: ctx,
                          initialTime: kick.values.whereType<DateTime>().isEmpty ? const TimeOfDay(hour: 15, minute: 0) : TimeOfDay.fromDateTime(base));
                      if (t == null) return;
                      setD(() {
                        for (final m in open) {
                          kick[m.id] = DateTime(d.year, d.month, d.day, t.hour, t.minute);
                        }
                      });
                    },
                  ),
                  TextButton(
                      onPressed: () => setD(() {
                            for (final v in pick.values) {
                              v.fillRange(0, 3, null);
                            }
                          }),
                      child: const Text('Καθαρισμός')),
                ]),
                const SizedBox(height: 6),
                const Text(
                    'Για κάθε αγώνα: διαιτητής και 2 βοηθοί. Η πρόταση προτιμά όσους έχουν λιγότερους ορισμούς, εναλλάσσει τον κεντρικό ρόλο, '
                    'αποφεύγει τις ίδιες ομάδες και δεν δίνει σε κανέναν δύο αγώνες την ίδια μέρα. Σε παρένθεση: ορισμοί στη σεζόν.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(height: 12),
                if (open.isEmpty) const Text('Όλοι οι αγώνες της αγωνιστικής έχουν ήδη φύλλο αγώνα.'),
                for (final m in open)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(10)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                        Text('${m.home} - ${m.away}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(kick[m.id] == null ? 'Χωρίς ημέρα/ώρα' : '${dayLabel(kick[m.id]!)} ${hhmm(kick[m.id]!)}',
                            style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      ]),
                      if (clash(m.id) != null)
                        Text(clash(m.id)!, style: TextStyle(color: zoneColors['down'], fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      LayoutBuilder(
                        builder: (_, box) => box.maxWidth >= 560
                            ? Row(children: [
                                for (var role = 0; role < 3; role++) ...[
                                  if (role > 0) const SizedBox(width: 8),
                                  Expanded(child: crewBox(m, role)),
                                ],
                              ])
                            : Column(children: [
                                for (var role = 0; role < 3; role++)
                                  Padding(padding: const EdgeInsets.only(bottom: 8), child: crewBox(m, role)),
                              ]),
                      ),
                    ]),
                  ),
                if (ms.length > open.length)
                  Text('${ms.length - open.length} αγώνες έχουν ήδη φύλλο αγώνα ή αποτέλεσμα και δεν αλλάζουν εδώ.',
                      style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(height: 4),
                const Text('Γιατρό και παρατηρητή τους ορίζεις πατώντας τον αγώνα στο Πρόγραμμα.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Άκυρο')),
            FilledButton(style: _compact, onPressed: () => Navigator.pop(ctx, true), child: const Text('Αποθήκευση')),
          ],
        );
      }),
    );
    if (ok != true) return;
    bool same(List<String?> a, List<String?> b) => a[0] == b[0] && a[1] == b[1] && a[2] == b[2];
    final changed = [
      for (final m in open)
        if (!same(pick[m.id]!, m.crew) || kick[m.id] != m.kickoff) m,
    ];
    if (changed.isEmpty) return;
    await _run(() async {
      for (final m in changed) {
        final c = pick[m.id]!;
        await Repo.updateMatch(m.id, {
          'referee_id': c[0],
          'ar1_id': c[1],
          'ar2_id': c[2],
          'kickoff': kick[m.id]?.toUtc().toIso8601String(),
        });
      }
    }, 'Αποθηκεύτηκαν οι ορισμοί σε ${changed.length} ${changed.length == 1 ? 'αγώνα' : 'αγώνες'}.', comp: _compId);
  }

  static AdminMatch _withKickoff(AdminMatch m, DateTime? k) => m.copyWith(kickoff: k);

  List<(String, String)>? _refs;

  String _refName(String? id) => id == null ? '—' : (_refs?.where((r) => r.$1 == id).firstOrNull?.$2 ?? 'Διαιτητής');

  String _crewLabel(AdminMatch m) {
    if (m.crew.every((c) => c == null)) return 'Χωρίς διαιτητές';
    final main = _refName(m.refereeId);
    final missing = m.crew.where((c) => c == null).length;
    return missing == 0 ? 'Δ: $main + 2 βοηθοί' : 'Δ: $main · λείπουν $missing';
  }

  String _matchMeta(AdminMatch m) {
    final parts = <String>[
      if (m.kickoff != null) '${dayLabel(m.kickoff!)} ${hhmm(m.kickoff!)}',
      if (m.venue != null && m.venue!.isNotEmpty) m.venue!,
      _crewLabel(m),
      switch (m.reportStatus) { 'final' => 'Φύλλο αγώνα: τελικό', 'halftime' => 'Φύλλο αγώνα: ημίχρονο', _ => m.finished ? 'Αποτέλεσμα από Ένωση' : 'Φύλλο αγώνα: εκκρεμεί' },
    ];
    return parts.join(' · ');
  }

  Future<void> _ensureRefs() async {
    if (_refs != null) return;
    try {
      final r = await Repo.unionReferees(widget.unionId);
      if (mounted) setState(() => _refs = r);
    } catch (_) {}
  }

  /// Η Ένωση ορίζει ημέρα/ώρα, γήπεδο και διαιτητή. Το σκορ το βάζει ο διαιτητής από το φύλλο αγώνα·
  /// η Ένωση μπορεί μόνο να το διορθώσει ή να ξανανοίξει το φύλλο.
  Future<void> _editMatch(AdminMatch m) async {
    await _ensureRefs();
    if (!mounted) return;
    DateTime? kickoff = m.kickoff;
    final crew = List<String?>.of(m.crew);
    final venue = TextEditingController(text: m.venue ?? '');
    final doctor = TextEditingController(text: m.doctor ?? '');
    final observer = TextEditingController(text: m.observer ?? '');
    final hs = TextEditingController(text: m.homeScore?.toString() ?? '');
    final as_ = TextEditingController(text: m.awayScore?.toString() ?? '');
    var correct = false;
    var reopen = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('${m.home} - ${m.away}'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                OutlinedButton.icon(
                  style: _compact,
                  icon: const Icon(Icons.event_outlined),
                  label: Text(kickoff == null ? 'Ορισμός ημέρας και ώρας' : '${dayLabel(kickoff!)} ${hhmm(kickoff!)}'),
                  onPressed: () async {
                    final base = kickoff ?? DateTime.now();
                    final d = await showDatePicker(
                        context: ctx, initialDate: base, firstDate: DateTime(2020), lastDate: DateTime(2035));
                    if (d == null || !ctx.mounted) return;
                    final t = await showTimePicker(context: ctx, initialTime: TimeOfDay.fromDateTime(base.hour == 0 ? DateTime(2000, 1, 1, 16) : base));
                    if (t == null) return;
                    setD(() => kickoff = DateTime(d.year, d.month, d.day, t.hour, t.minute));
                  },
                ),
                const SizedBox(height: 12),
                TextField(controller: venue, decoration: const InputDecoration(labelText: 'Γήπεδο')),
                const SizedBox(height: 12),
                for (var role = 0; role < 3; role++) ...[
                  DropdownButtonFormField<String?>(
                    key: ValueKey('crew-$role-${crew[role]}'),
                    initialValue: crew[role],
                    isExpanded: true,
                    decoration: InputDecoration(labelText: crewRoles[role]),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('—')),
                      for (final r in _refs ?? <(String, String)>[])
                        DropdownMenuItem<String?>(
                          value: r.$1,
                          enabled: !crew.asMap().entries.any((e) => e.key != role && e.value == r.$1),
                          child: Text(r.$2),
                        ),
                    ],
                    onChanged: role == 0 && m.reportStatus != 'none' ? null : (v) => setD(() => crew[role] = v),
                  ),
                  const SizedBox(height: 10),
                ],
                if (m.reportStatus != 'none')
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text('Ο διαιτητής έχει ήδη ανοίξει το φύλλο αγώνα και δεν αλλάζει.',
                        style: TextStyle(color: AppColors.muted, fontSize: 12)),
                  ),
                TextField(controller: doctor, decoration: const InputDecoration(labelText: 'Γιατρός αγώνα (προαιρετικό)')),
                const SizedBox(height: 10),
                TextField(controller: observer, decoration: const InputDecoration(labelText: 'Παρατηρητής αγώνα (προαιρετικό)')),
                const SizedBox(height: 16),
                Text(
                    m.reportStatus == 'final'
                        ? 'Αποτέλεσμα από φύλλο αγώνα: ${m.homeScore} - ${m.awayScore} (ημ. ${m.htHome ?? '-'} - ${m.htAway ?? '-'})'
                        : m.reportStatus == 'halftime'
                            ? 'Ημίχρονο από φύλλο αγώνα: ${m.htHome} - ${m.htAway}'
                            : 'Το αποτέλεσμα θα το συμπληρώσει ο διαιτητής στο φύλλο αγώνα.',
                    style: const TextStyle(fontSize: 13)),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: correct,
                  onChanged: (v) => setD(() => correct = v ?? false),
                  title: const Text('Διόρθωση αποτελέσματος από την Ένωση'),
                ),
                if (correct)
                  Row(children: [
                    Expanded(child: TextField(controller: hs, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: m.home))),
                    const SizedBox(width: 12),
                    Expanded(child: TextField(controller: as_, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: m.away))),
                  ]),
                if (m.reportStatus != 'none')
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: reopen,
                    onChanged: (v) => setD(() => reopen = v ?? false),
                    title: const Text('Επαναφορά φύλλου αγώνα'),
                    subtitle: const Text('Σβήνει σκορ και φύλλο ώστε ο διαιτητής να το συμπληρώσει ξανά.'),
                  ),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Άκυρο')),
            FilledButton(style: _compact, onPressed: () => Navigator.pop(ctx, true), child: const Text('Αποθήκευση')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final values = <String, dynamic>{
      'kickoff': kickoff?.toUtc().toIso8601String(),
      'venue': venue.text.trim().isEmpty ? null : venue.text.trim(),
      'referee_id': crew[0],
      'ar1_id': crew[1],
      'ar2_id': crew[2],
      'doctor': doctor.text.trim().isEmpty ? null : doctor.text.trim(),
      'observer': observer.text.trim().isEmpty ? null : observer.text.trim(),
    };
    if (reopen) {
      values.addAll({
        'home_score': null, 'away_score': null, 'ht_home': null, 'ht_away': null,
        'report': <String, dynamic>{}, 'report_status': 'none', 'report_submitted_at': null, 'status': 'scheduled',
      });
    } else if (correct) {
      final h = int.tryParse(hs.text.trim()), a = int.tryParse(as_.text.trim());
      if (h == null || a == null || h < 0 || a < 0) {
        if (mounted) showMessage(context, 'Γράψε έγκυρο σκορ.');
        return;
      }
      values.addAll({'home_score': h, 'away_score': a, 'status': 'finished'});
    }
    await _run(() => Repo.updateMatch(m.id, values), 'Ο αγώνας ενημερώθηκε.', comp: _compId);
  }

  Widget _roundBlock(String title, List<AdminMatch> ms, {bool collapsible = false}) {
    final lines = [
      for (final m in ms)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _editMatch(m),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                Row(children: [
                  Expanded(child: Text(m.home, textAlign: TextAlign.right, overflow: TextOverflow.ellipsis)),
                  SizedBox(
                    width: 64,
                    child: Text(
                        m.finished
                            ? '${m.homeScore} - ${m.awayScore}'
                            : m.htHome != null
                                ? '${m.htHome} - ${m.htAway}'
                                : '–',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w700, color: m.finished || m.htHome == null ? null : zoneColors['barrage'])),
                  ),
                  Expanded(child: Text(m.away, overflow: TextOverflow.ellipsis)),
                ]),
                const SizedBox(height: 2),
                Text(_matchMeta(m), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ]),
            ),
          ),
        ),
    ];
    if (!collapsible) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.muted)),
        ...lines,
      ]);
    }
    return AppCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${ms.length} αγώνες · ${ms.where((m) => m.finished).length} με αποτέλεσμα'
              '${ms.any((m) => !m.finished && !m.crewComplete) ? ' · ${ms.where((m) => !m.finished && !m.crewComplete).length} με ελλιπή διαιτησία' : ''}',
              style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          children: [
            if (ms.any((m) => !m.finished))
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  style: _compact,
                  onPressed: () => _assignRound(title, ms),
                  icon: const Icon(Icons.sports_outlined),
                  label: const Text('Ορισμοί διαιτησίας'),
                ),
              ),
            ...lines,
          ],
        ),
      ),
    );
  }
}

class _Row {
  _Row(this.id, this.name);
  final String id, name;
  int p = 0, w = 0, d = 0, l = 0, gf = 0, ga = 0;
  int get gd => gf - ga;
  int get pts => w * 3 + d;
  void add(int f, int a) {
    p++;
    gf += f;
    ga += a;
    if (f > a) {
      w++;
    } else if (f == a) {
      d++;
    } else {
      l++;
    }
  }
}

class _StandingsTable extends StatelessWidget {
  const _StandingsTable({required this.rows, this.highlight = 0, this.zones});
  final List<_Row> rows;
  final int highlight;
  final TableZones? zones;

  @override
  Widget build(BuildContext context) {
    const head = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted);
    Widget cell(String t, {TextStyle? style, double w = 36}) => SizedBox(width: w, child: Text(t, textAlign: TextAlign.center, style: style));
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          cell('#', style: head, w: 28),
          const Expanded(child: Text('Ομάδα', style: head)),
          cell('Αγ', style: head),
          cell('Ν', style: head),
          cell('Ι', style: head),
          cell('Η', style: head),
          cell('Γκολ', style: head, w: 56),
          cell('Βαθ', style: head, w: 44),
        ]),
      ),
      for (var i = 0; i < rows.length; i++)
        Container(
          decoration: BoxDecoration(
            color: i < highlight
                ? AppColors.accent.withValues(alpha: 0.18)
                : zoneColors[zones?.zoneAt(i, rows.length)]?.withValues(alpha: 0.08),
            border: Border(
              top: const BorderSide(color: AppColors.line),
              left: BorderSide(color: zoneColors[zones?.zoneAt(i, rows.length)] ?? Colors.transparent, width: 4),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            cell('${i + 1}', w: 28, style: const TextStyle(fontWeight: FontWeight.w700)),
            Expanded(child: Text(rows[i].name, overflow: TextOverflow.ellipsis)),
            cell('${rows[i].p}'),
            cell('${rows[i].w}'),
            cell('${rows[i].d}'),
            cell('${rows[i].l}'),
            cell('${rows[i].gf}:${rows[i].ga}', w: 56),
            cell('${rows[i].pts}', w: 44, style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
        ),
    ]);
  }
}
