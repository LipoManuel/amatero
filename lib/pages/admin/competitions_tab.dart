import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repo.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../auth_layout.dart';

/// Καρτέλα «Διοργανώσεις» της Ένωσης: σεζόν, πρωταθλήματα, κύπελλο, ομάδες και κανονισμός.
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
  String? _seasonId;
  bool _loading = true;
  String? _error;
  final _regs = TextEditingController();
  bool _regsDirty = false;

  SeasonInfo? get _season => _seasons.where((s) => s.id == _seasonId).firstOrNull;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _regs.dispose();
    super.dispose();
  }

  Future<void> _load({String? select}) async {
    setState(() => _loading = true);
    try {
      final seasons = await Repo.seasonInfos(widget.unionId);
      final clubs = await Repo.unionClubs(widget.unionId);
      final id = select ??
          (seasons.any((s) => s.id == _seasonId) ? _seasonId : null) ??
          seasons.where((s) => s.isCurrent).firstOrNull?.id ??
          seasons.firstOrNull?.id;
      final comps = id == null ? <CompetitionInfo>[] : await Repo.competitionInfos(id);
      if (!mounted) return;
      setState(() {
        _seasons = seasons;
        _clubs = clubs;
        _seasonId = id;
        _comps = comps;
        _error = null;
        _loading = false;
        if (!_regsDirty || select != null) {
          _regs.text = _season?.regulations ?? '';
          _regsDirty = false;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Δεν φόρτωσαν οι διοργανώσεις.';
        });
      }
    }
  }

  Future<void> _run(Future<void> Function() action, String done, {String? select}) async {
    try {
      await action();
      if (mounted) showMessage(context, done);
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.code == '23505' ? 'Υπάρχει ήδη με αυτό το όνομα.' : e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'Η αλλαγή δεν αποθηκεύτηκε.');
    }
    await _load(select: select);
  }

  // ---- Σεζόν ----

  static String _suggestSeason(List<SeasonInfo> existing) {
    final now = DateTime.now();
    var y = now.month >= 7 ? now.year : now.year - 1;
    String name(int y) => '$y-${(y + 1) % 100 < 10 ? '0' : ''}${(y + 1) % 100}';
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
                  subtitle: const Text('Ίδια πρωταθλήματα, κύπελλο, ομάδες και κανονισμός. Τα αλλάζεις μετά.'),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Δημιουργία')),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    String? newId;
    await _run(() async {
      newId = await Repo.createSeason(widget.unionId, name.text.trim(), isCurrent: current);
      if (copy && prev != null) {
        if (prev.regulations?.isNotEmpty == true) await Repo.updateSeason(newId!, {'regulations': prev.regulations});
        for (final c in _comps) {
          final id = await Repo.createCompetition(newId!, name: c.name, kind: c.kind, category: c.category, sortOrder: c.sortOrder);
          await Repo.setCompetitionClubs(id, c.clubIds);
        }
      }
    }, 'Δημιουργήθηκε η σεζόν ${name.text.trim()}');
    if (newId != null) await _load(select: newId);
  }

  Future<void> _deleteSeason(SeasonInfo s) async {
    final ok = await _confirm('Διαγραφή σεζόν ${s.name};',
        'Θα διαγραφούν όλα τα πρωταθλήματα, το κύπελλο, οι αγώνες και ο κανονισμός της σεζόν. Δεν αναιρείται.');
    if (ok) await _run(() => Repo.deleteSeason(s.id), 'Διαγράφηκε η σεζόν ${s.name}', select: null);
  }

  // ---- Διοργανώσεις ----

  Future<void> _newCompetition(String kind) async {
    final cup = kind == 'cup';
    final leagues = _comps.where((c) => !c.isCup).length;
    const levels = ['Α΄ Κατηγορία', 'Β΄ Κατηγορία', 'Γ΄ Κατηγορία', 'Δ΄ Κατηγορία'];
    final name = TextEditingController(text: cup ? 'Κύπελλο' : (leagues < levels.length ? levels[leagues] : ''));
    final group = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(cup ? 'Νέο κύπελλο' : 'Νέο πρωτάθλημα'),
        content: SizedBox(
          width: 420,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Όνομα', border: OutlineInputBorder())),
            if (!cup) ...[
              const SizedBox(height: 12),
              TextField(
                controller: group,
                decoration: const InputDecoration(labelText: 'Όμιλος (προαιρετικό), π.χ. 1ος Όμιλος', border: OutlineInputBorder()),
              ),
            ],
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Δημιουργία')),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty || _seasonId == null) return;
    final g = group.text.trim();
    final full = g.isEmpty ? name.text.trim() : '${name.text.trim()} – $g';
    await _run(
      () => Repo.createCompetition(_seasonId!, name: full, kind: kind, category: g.isEmpty ? null : g, sortOrder: cup ? 100 : leagues),
      'Δημιουργήθηκε: $full',
    );
  }

  Future<void> _deleteCompetition(CompetitionInfo c) async {
    final ok = await _confirm('Διαγραφή «${c.name}»;', 'Θα διαγραφούν και οι αγώνες της διοργάνωσης. Δεν αναιρείται.');
    if (ok) await _run(() => Repo.deleteCompetition(c.id), 'Διαγράφηκε: ${c.name}');
  }

  Future<void> _editClubs(CompetitionInfo c) async {
    final selected = {...c.clubIds};
    final search = TextEditingController();
    // Σε ποιο άλλο πρωτάθλημα της σεζόν είναι ήδη κάθε ομάδα.
    final elsewhere = <String, String>{
      for (final o in _comps.where((o) => !o.isCup && o.id != c.id))
        for (final id in o.clubIds) id: o.name,
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setLocal) {
        final q = search.text.trim().toLowerCase();
        final shown = _clubs.where((cl) => q.isEmpty || '${cl.name} ${cl.city ?? ''}'.toLowerCase().contains(q)).toList();
        return AlertDialog(
          title: Text('Ομάδες: ${c.name}'),
          content: SizedBox(
            width: 480,
            height: 480,
            child: Column(children: [
              TextField(
                controller: search,
                onChanged: (_) => setLocal(() {}),
                decoration: const InputDecoration(hintText: 'Αναζήτηση σωματείου', prefixIcon: Icon(Icons.search), isDense: true, border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Text('${selected.length} επιλεγμένες', style: const TextStyle(color: AppColors.muted)),
                const Spacer(),
                TextButton(
                  onPressed: () => setLocal(() => selected.addAll(shown.where((cl) => c.isCup || !elsewhere.containsKey(cl.id)).map((cl) => cl.id))),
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
                            subtitle: Text([
                              cl.city,
                              if (!c.isCup && elsewhere[cl.id] != null) 'ήδη στο ${elsewhere[cl.id]}',
                            ].whereType<String>().join(' · ')),
                          ),
                      ]),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Αποθήκευση')),
          ],
        );
      }),
    );
    if (ok == true) await _run(() => Repo.setCompetitionClubs(c.id, selected), 'Αποθηκεύτηκαν οι ομάδες (${selected.length})');
  }

  Future<bool> _confirm(String title, String body) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ναι, διαγραφή'),
            ),
          ],
        ),
      ) ==
      true;

  // ---- Εμφάνιση ----

  @override
  Widget build(BuildContext context) {
    if (_loading && _seasons.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Text(_error!, style: TextStyle(color: Colors.red.shade700)));
    final s = _season;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Διοργανώσεις', style: display(26, weight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('Κάθε σεζόν φτιάχνεις τα πρωταθλήματα, το κύπελλο και τον κανονισμό της.', style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 16),
            Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
              if (_seasons.isNotEmpty)
                SizedBox(
                  width: 220,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('season-$_seasonId-${_seasons.length}'),
                    initialValue: _seasonId,
                    decoration: const InputDecoration(labelText: 'Σεζόν', isDense: true, border: OutlineInputBorder()),
                    items: [
                      for (final x in _seasons) DropdownMenuItem(value: x.id, child: Text(x.isCurrent ? '${x.name} (τρέχουσα)' : x.name)),
                    ],
                    onChanged: (v) => _load(select: v),
                  ),
                ),
              FilledButton.icon(onPressed: _newSeason, icon: const Icon(Icons.add), label: const Text('Νέα σεζόν')),
              if (s != null && !s.isCurrent)
                OutlinedButton(
                  onPressed: () => _run(() => Repo.updateSeason(s.id, {'is_current': true}), 'Η ${s.name} είναι τώρα η τρέχουσα σεζόν'),
                  child: const Text('Ορισμός ως τρέχουσα'),
                ),
              if (s != null)
                IconButton(
                  tooltip: 'Διαγραφή σεζόν',
                  onPressed: () => _deleteSeason(s),
                  icon: Icon(Icons.delete_outline, color: Colors.red.shade700),
                ),
            ]),
            if (s == null) ...[
              const SizedBox(height: 32),
              const Text('Δεν υπάρχει ακόμα σεζόν. Πάτα «Νέα σεζόν» για να ξεκινήσεις.', style: TextStyle(color: AppColors.muted)),
            ] else ...[
              _section('Πρωταθλήματα', 'Νέο πρωτάθλημα', () => _newCompetition('league'), _comps.where((c) => !c.isCup).toList(),
                  'Δεν υπάρχει ακόμα πρωτάθλημα σε αυτή τη σεζόν.'),
              _section('Κύπελλο', 'Νέο κύπελλο', () => _newCompetition('cup'), _comps.where((c) => c.isCup).toList(),
                  'Δεν υπάρχει ακόμα κύπελλο σε αυτή τη σεζόν.'),
              const SizedBox(height: 28),
              Text('Κανονισμός / Καταστατικό σεζόν', style: display(18, weight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Η προκήρυξη της σεζόν: συστήματα διεξαγωγής, ανόδους-υποβιβασμούς, κανόνες ηλικιών, πειθαρχικά κ.λπ.',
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
          ]),
        ),
      ),
    );
  }

  Widget _section(String title, String addLabel, VoidCallback onAdd, List<CompetitionInfo> list, String empty) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 28),
        Row(children: [
          Expanded(child: Text(title, style: display(18, weight: FontWeight.w700))),
          OutlinedButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: Text(addLabel)),
        ]),
        const SizedBox(height: 10),
        if (list.isEmpty) Text(empty, style: const TextStyle(color: AppColors.muted)),
        for (final c in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 16,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      c.clubIds.isEmpty ? 'Δεν έχουν μπει ομάδες' : '${c.clubIds.length} ${c.clubIds.length == 1 ? 'ομάδα' : 'ομάδες'}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ]),
                  Wrap(spacing: 8, children: [
                    FilledButton.icon(onPressed: () => _editClubs(c), icon: const Icon(Icons.groups_outlined, size: 18), label: const Text('Ομάδες')),
                    IconButton(
                      tooltip: 'Διαγραφή',
                      onPressed: () => _deleteCompetition(c),
                      icon: Icon(Icons.delete_outline, color: Colors.red.shade700),
                    ),
                  ]),
                ],
              ),
            ),
          ),
      ]);
}
