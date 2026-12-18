import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/repo.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../auth_layout.dart';
import 'competitions_tab.dart';
import 'referee_page.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});
  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  Profile? _me;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Repo.myProfile().then((p) => setState(() {
          _me = p;
          _loading = false;
        }));
  }

  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final me = _me;
    if (me != null && me.role == 'eps_admin' && me.status == 'approved' && me.unionId != null) {
      return _UnionDashboard(me: me, onLogout: _logout);
    }
    if (me != null && me.role == 'referee' && me.status == 'approved') {
      return RefereeDashboard(me: me, onLogout: _logout);
    }
    if (me != null && me.status == 'approved' && const {'club_admin', 'player', 'coach'}.contains(me.role)) {
      return _ClubRedirect(onLogout: _logout);
    }
    if (me == null || me.role != 'super_admin' || me.status != 'approved') {
      return Scaffold(
        appBar: const SiteHeader(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(
                    me?.status == 'pending'
                        ? 'Η αίτησή σου περιμένει έγκριση'
                        : me?.status == 'disabled'
                            ? 'Ο λογαριασμός σου είναι απενεργοποιημένος'
                            : me?.status == 'rejected'
                                ? 'Η αίτησή σου απορρίφθηκε'
                                : 'Ο πίνακας ελέγχου έρχεται σύντομα',
                    style: display(26, weight: FontWeight.w700)),
                const SizedBox(height: 12),
                Text(
                  me?.status == 'pending'
                      ? 'Θα λάβεις email μόλις εγκριθεί ο λογαριασμός σου.'
                      : me?.status == 'disabled' || me?.status == 'rejected'
                          ? 'Για οποιαδήποτε απορία επικοινώνησε με τη διαχείριση του Amatero.'
                          : 'Ο πίνακας για ${roleLabels[me?.role] ?? 'τον ρόλο σου'} είναι στην επόμενη έκδοση.',
                  style: const TextStyle(fontSize: 15, color: AppColors.muted),
                ),
                const SizedBox(height: 24),
                OutlinedButton(onPressed: _logout, child: const Text('Αποσύνδεση')),
              ]),
            ),
          ),
        ),
      );
    }
    return DefaultTabController(
      length: 4,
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
              child: const Text('SUPER ADMIN', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.brand, letterSpacing: 0.5)),
            ),
          ]),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: _logout,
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
            tabs: [Tab(text: 'Επισκόπηση'), Tab(text: 'Αιτήσεις'), Tab(text: 'Χρήστες'), Tab(text: 'Ενώσεις')],
          ),
        ),
        body: TabBarView(children: [
          _Overview(name: me.fullName ?? me.email),
          const _Users(
            title: 'Αιτήσεις',
            sections: [
              ('Ενώσεις (ΕΠΣ)', {'eps_admin'}),
              ('Scouts & Μάνατζερ', {'scout', 'agent'}),
            ],
            pendingOnly: true,
            approveRoles: {'eps_admin', 'scout', 'agent'},
            canDelete: true,
          ),
          const _Users(
            title: 'Χρήστες',
            sections: [('', null)],
            pendingOnly: false,
            directory: true,
            approveRoles: {'eps_admin', 'scout', 'agent'},
            canDelete: true,
          ),
          const _Unions(),
        ]),
      ),
    );
  }
}

Widget _page(List<Widget> children) => SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    );

class _Overview extends StatelessWidget {
  const _Overview({required this.name});
  final String name;
  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: Repo.counts(),
        builder: (context, snap) {
          final c = snap.data;
          Widget stat(String label, String key, IconData icon) => SizedBox(
                width: 250,
                child: AppCard(
                  padding: const EdgeInsets.all(20),
                  child: Row(children: [
                    Icon(icon, color: AppColors.brand, size: 28),
                    const SizedBox(width: 16),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c == null ? '…' : '${c[key]}', style: display(30)),
                      Text(label, style: const TextStyle(color: AppColors.muted)),
                    ]),
                  ]),
                ),
              );
          return _page([
            Text('Καλώς ήρθες, $name', style: display(30, weight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('Εικόνα όλης της πλατφόρμας Amatero.', style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 24),
            Wrap(spacing: 16, runSpacing: 16, children: [
              stat('Ενώσεις', 'unions', Icons.account_balance_outlined),
              stat('Σωματεία', 'clubs', Icons.shield_outlined),
              stat('Αγώνες', 'matches', Icons.sports_soccer),
              stat('Χρήστες', 'profiles', Icons.people_outline),
            ]),
          ]);
        },
      );
}

/// Λίστα χρηστών σε ενότητες ανά ρόλο. `roles == null` σημαίνει όλοι.
class _Users extends StatefulWidget {
  const _Users({
    required this.title,
    required this.sections,
    required this.pendingOnly,
    required this.approveRoles,
    this.manageRoles,
    this.canDelete = false,
    this.directory = false,
    this.searchable = false,
  });
  final String title;
  final List<(String, Set<String>?)> sections;
  final bool pendingOnly;
  /// Ρόλοι των οποίων τις αιτήσεις εγκρίνει όποιος βλέπει τη λίστα.
  final Set<String> approveRoles;
  /// Ρόλοι που μπορεί να ενεργοποιεί/απενεργοποιεί. `null` σημαίνει όλοι εκτός Super Admin.
  final Set<String>? manageRoles;
  final bool canDelete;
  /// Κατάλογος με κατηγορίες, αναζήτηση και φίλτρα (Super Admin).
  final bool directory;
  /// Μπάρα αναζήτησης και φίλτρα πάνω από τη λίστα.
  final bool searchable;
  @override
  State<_Users> createState() => _UsersState();
}

class _UsersState extends State<_Users> {
  late Future<List<Profile>> _future = Repo.profiles();

  // Κατάλογος: κατηγορία, αναζήτηση, φίλτρα.
  static const _categories = [
    ('Admin', 'super_admin', Icons.shield_outlined),
    ('Πρόεδροι ΕΠΣ', 'eps_admin', Icons.account_balance_outlined),
    ('Πρόεδροι σωματείων', 'club_admin', Icons.groups_outlined),
    ('Διαιτητές', 'referee', Icons.sports_outlined),
    ('Ποδοσφαιριστές', 'player', Icons.sports_soccer_outlined),
    ('Scouts', 'scout', Icons.search_outlined),
    ('Μάνατζερ', 'agent', Icons.handshake_outlined),
  ];
  String _cat = 'eps_admin';
  final _search = TextEditingController();
  String? _fUnion, _fRegion, _fCity, _fStatus;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Profile p) {
    final q = _norm(_search.text.trim());
    if (q.isNotEmpty) {
      final hay = _norm([
        p.fullName, p.email, p.phone, p.unionName, p.clubName, p.clubRequest?['club_name'], p.unionRequest?['union_name'],
        p.city, p.organization, p.licenseNo, p.position,
      ].whereType<String>().join(' '));
      if (!q.split(RegExp(r'\s+')).every(hay.contains)) return false;
    }
    if (_fUnion != null && p.unionName != _fUnion) return false;
    if (_fRegion != null && p.region != _fRegion) return false;
    if (_fCity != null && p.city != _fCity) return false;
    if (_fStatus != null && p.status != _fStatus) return false;
    return true;
  }

  _UserCard _card(Profile p) => _UserCard(
        p: p,
        onSet: _set,
        onDelete: widget.canDelete && p.role != 'super_admin' ? _delete : null,
        canApprove: widget.approveRoles.contains(p.role),
        canManage: p.role != 'super_admin' && (widget.manageRoles == null || widget.manageRoles!.contains(p.role)),
      );

  static String _sortKey(Profile p) => _norm(p.clubName ?? p.fullName ?? p.email);

  /// Πεζά και χωρίς τόνους, για αναζήτηση.
  static String _norm(String s) {
    const from = 'άέήίόύώϊϋΐΰς';
    const to = 'αεηιουωιυιυσ';
    final b = StringBuffer();
    for (final ch in s.toLowerCase().split('')) {
      final i = from.indexOf(ch);
      b.write(i >= 0 ? to[i] : ch);
    }
    return b.toString();
  }

  Widget _dropdown(String label, String? value, Iterable<String?> options, ValueChanged<String?> onChanged,
      {Map<String, String> labels = const {}}) {
    final items = options.whereType<String>().toSet().toList()..sort();
    return SizedBox(
      width: 200,
      child: DropdownButtonFormField<String?>(
        key: ValueKey('$label|$value|${items.length}'),
        initialValue: items.contains(value) ? value : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: label, isDense: true, border: const OutlineInputBorder()),
        items: [
          const DropdownMenuItem<String?>(value: null, child: Text('Όλες/Όλοι')),
          for (final o in items) DropdownMenuItem<String?>(value: o, child: Text(labels[o] ?? o, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: onChanged,
      ),
    );
  }

  Widget _filters(List<Profile> all, List<Profile> inCat, {required bool hasUnion, required bool hasCity}) {
    final anyFilter = _search.text.isNotEmpty || _fUnion != null || _fRegion != null || _fCity != null || _fStatus != null;
    return AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Αναζήτηση με όνομα, email, τηλέφωνο, σωματείο...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(_search.clear)),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (hasUnion) _dropdown('ΕΠΣ', _fUnion, all.map((p) => p.unionName), (v) => setState(() => _fUnion = v)),
            if (hasUnion) _dropdown('Περιοχή', _fRegion, all.map((p) => p.region), (v) => setState(() => _fRegion = v)),
            if (hasCity)
              _dropdown('Πόλη / χωριό', _fCity, inCat.where((p) => _fUnion == null || p.unionName == _fUnion).map((p) => p.city),
                  (v) => setState(() => _fCity = v)),
            _dropdown('Κατάσταση', _fStatus, _UserCard.statusLabels.keys, (v) => setState(() => _fStatus = v),
                labels: _UserCard.statusLabels),
            if (anyFilter)
              TextButton.icon(
                onPressed: () => setState(() {
                  _search.clear();
                  _fUnion = _fRegion = _fCity = _fStatus = null;
                }),
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('Καθαρισμός'),
              ),
          ]),
        ]),
      );
  }

  Widget _directory(List<Profile> all) {
    final inCat = all.where((p) => p.role == _cat).toList();
    final list = inCat.where(_matches).toList()
      ..sort((a, b) => _sortKey(a).compareTo(_sortKey(b)));
    final hasUnion = {'eps_admin', 'club_admin', 'referee'}.contains(_cat);
    final hasCity = {'eps_admin', 'club_admin'}.contains(_cat);
    return _page([
      Text(widget.title, style: display(26, weight: FontWeight.w700)),
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final (label, role, icon) in _categories)
          _CategoryCard(
            label: label,
            icon: icon,
            count: all.where((p) => p.role == role).length,
            selected: _cat == role,
            onTap: () => setState(() {
              _cat = role;
              _fCity = null;
            }),
          ),
      ]),
      const SizedBox(height: 20),
      _filters(all, inCat, hasUnion: hasUnion, hasCity: hasCity),
      const SizedBox(height: 16),
      Text('${list.length} ${list.length == 1 ? 'χρήστης' : 'χρήστες'}', style: const TextStyle(color: AppColors.muted)),
      const SizedBox(height: 10),
      if (list.isEmpty)
        Text(
          _cat == 'player'
              ? 'Η εγγραφή ποδοσφαιριστών δεν υπάρχει ακόμα.'
              : (inCat.isEmpty ? 'Δεν υπάρχουν χρήστες σε αυτή την κατηγορία.' : 'Κανένα αποτέλεσμα με αυτά τα φίλτρα.'),
          style: const TextStyle(color: AppColors.muted),
        ),
      for (final p in list)
        _UserCard(
          p: p,
          onSet: _set,
          onDelete: widget.canDelete && p.role != 'super_admin' ? _delete : null,
          canApprove: widget.approveRoles.contains(p.role),
          canManage: p.role != 'super_admin' && (widget.manageRoles == null || widget.manageRoles!.contains(p.role)),
        ),
    ]);
  }

  Future<void> _set(Profile p, String status) async {
    try {
      await Repo.setStatus(p.id, status);
      setState(() => _future = Repo.profiles());
      final done = switch (status) {
        'approved' => p.status == 'disabled' ? 'Ενεργοποιήθηκε' : 'Εγκρίθηκε',
        'disabled' => 'Απενεργοποιήθηκε',
        _ => 'Απορρίφθηκε',
      };
      if (mounted) showMessage(context, '$done: ${p.email}');
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'Η αλλαγή δεν αποθηκεύτηκε.');
    }
  }

  Future<void> _delete(Profile p) async {
    Map<String, dynamic> scope;
    try {
      scope = await Repo.deleteUserPreview(p.id);
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message);
      return;
    } catch (_) {
      if (mounted) showMessage(context, 'Δεν φόρτωσαν τα στοιχεία του χρήστη.');
      return;
    }
    if (!mounted) return;
    final unions = List<String>.from(scope['unions'] ?? const []);
    final clubs = List<String>.from(scope['clubs'] ?? const []);
    final users = (scope['users'] as num?)?.toInt() ?? 0;
    final matches = (scope['matches'] as num?)?.toInt() ?? 0;
    final also = [
      if (unions.isNotEmpty) 'Ένωση: ${unions.join(', ')}, με τα μέλη, τις σεζόν και τις διοργανώσεις της',
      if (clubs.isNotEmpty) '${clubs.length == 1 ? 'Σωματείο' : 'Σωματεία (${clubs.length})'}: ${clubs.join(', ')}',
      if (users > 0) '$users ${users == 1 ? 'ακόμα λογαριασμός' : 'ακόμα λογαριασμοί'} που ανήκουν σε αυτά',
      if (matches > 0) '$matches ${matches == 1 ? 'αγώνας' : 'αγώνες'}',
    ];
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Είσαι σίγουρος;'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Θα διαγραφεί οριστικά ο λογαριασμός ${p.email}.'),
            if (also.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Μαζί του διαγράφονται:', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              for (final line in also) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $line')),
            ],
            const SizedBox(height: 12),
            Text('Η διαγραφή δεν αναιρείται. Αν θέλεις απλώς να μην μπαίνει, πάτα «Απενεργοποίηση».',
                style: TextStyle(color: Colors.red.shade700)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ακύρωση')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ναι, διαγραφή'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Repo.deleteUser(p.id);
      setState(() => _future = Repo.profiles());
      if (mounted) showMessage(context, 'Διαγράφηκε: ${p.email}');
    } on PostgrestException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'Η διαγραφή δεν έγινε.');
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Δεν φόρτωσαν οι χρήστες.', style: TextStyle(color: Colors.red.shade700)));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final all = snap.data!.where((p) => p.role != 'super_admin' || !widget.pendingOnly).toList();
          if (widget.directory) return _directory(all);
          final searchRoles = widget.sections.expand((e) => e.$2 ?? const <String>{}).toSet();
          final inScope = all.where((p) => searchRoles.contains(p.role)).toList();
          return _page([
            Text(widget.title, style: display(26, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (widget.searchable) ...[
              const SizedBox(height: 8),
              _filters(all, inScope, hasUnion: false, hasCity: searchRoles.contains('club_admin')),
              const SizedBox(height: 12),
            ],
            for (final (label, roles) in widget.sections) ...[
              if (label.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(label, style: display(18, weight: FontWeight.w700)),
                const SizedBox(height: 10),
              ] else
                const SizedBox(height: 8),
              ...() {
                final list = all
                    .where((p) => (roles == null || roles.contains(p.role)) && (!widget.pendingOnly || p.status == 'pending'))
                    .where((p) => !widget.searchable || _matches(p))
                    .toList();
                if (widget.searchable) list.sort((a, b) => _sortKey(a).compareTo(_sortKey(b)));
                if (list.isEmpty) {
                  return [Text(widget.pendingOnly ? 'Δεν υπάρχουν αιτήσεις σε αναμονή.' : 'Δεν υπάρχουν χρήστες.', style: const TextStyle(color: AppColors.muted))];
                }
                return [
                  if (widget.searchable)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text('${list.length} από ${inScope.length}', style: const TextStyle(color: AppColors.muted)),
                    ),
                  if (widget.searchable)
                    _UserGrid(cards: [for (final p in list) _card(p)])
                  else
                    for (final p in list) _card(p),
                ];
              }(),
            ],
          ]);
        },
      );
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.p, required this.onSet, required this.canApprove, required this.canManage, this.onDelete});
  final Profile p;
  /// Μπορεί να εγκρίνει ή να απορρίψει την αίτηση.
  final bool canApprove;
  /// Μπορεί να ενεργοποιεί ή να απενεργοποιεί τον εγκεκριμένο χρήστη.
  final bool canManage;
  final Future<void> Function(Profile, String) onSet;
  final Future<void> Function(Profile)? onDelete;
  static const statusLabels = {
    'pending': 'Σε αναμονή',
    'approved': 'Ενεργός',
    'rejected': 'Απορρίφθηκε',
    'disabled': 'Απενεργοποιημένος',
  };

  List<Widget> _actions() {
    const size = Size(120, 44);
    final isRequest = p.status == 'pending' || p.status == 'rejected';
    return [
      if (isRequest && canApprove) ...[
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: size),
          onPressed: () => onSet(p, 'approved'),
          child: Text(p.unionRequest != null && p.unionRequest!['union_id'] == null
              ? 'Έγκριση και δημιουργία Ένωσης'
              : (p.clubRequest != null && p.clubRequest!['club_id'] == null ? 'Έγκριση και δημιουργία σωματείου' : 'Έγκριση')),
        ),
        if (p.status == 'pending')
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: size),
            onPressed: () => onSet(p, 'rejected'),
            child: const Text('Απόρριψη'),
          ),
      ],
      if (!isRequest && canManage)
        p.status == 'disabled'
            ? FilledButton(
                style: FilledButton.styleFrom(minimumSize: size),
                onPressed: () => onSet(p, 'approved'),
                child: const Text('Ενεργοποίηση'),
              )
            : OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: size),
                onPressed: () => onSet(p, 'disabled'),
                child: const Text('Απενεργοποίηση'),
              ),
      if (onDelete != null)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: size, foregroundColor: Colors.red.shade700, side: BorderSide(color: Colors.red.shade200)),
          onPressed: () => onDelete!(p),
          icon: const Icon(Icons.delete_outline, size: 18),
          label: const Text('Διαγραφή'),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final actions = _actions();
    final details = [
      roleLabels[p.role],
      p.unionName,
      if (p.clubName != null) p.clubName,
      if (p.organization?.isNotEmpty == true) p.organization,
      if (p.licenseNo?.isNotEmpty == true) 'Άδεια: ${p.licenseNo}',
      if (p.position?.isNotEmpty == true) p.position,
      statusLabels[p.status],
    ].whereType<String>().join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Wrap(spacing: 16, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, alignment: WrapAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.fullName?.isNotEmpty == true ? p.fullName! : p.email, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text('${p.email}${p.phone?.isNotEmpty == true ? ' · ${p.phone}' : ''}', style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 6),
            Text(details, style: const TextStyle(fontSize: 13)),
            if (p.clubRequest != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFF1F5F3), borderRadius: BorderRadius.circular(8)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Σωματείο: ${p.clubRequest!['club_name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (p.clubRequest!['founded_year'] != null) 'Ίδρυση ${p.clubRequest!['founded_year']}',
                      p.clubRequest!['city'],
                      p.clubRequest!['home_ground'],
                      p.clubRequest!['colors'],
                      p.clubRequest!['club_email'],
                      p.clubRequest!['club_phone'],
                    ].whereType<String>().where((e) => e.isNotEmpty).join(' · '),
                    style: const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ]),
              ),
            ],
            if (p.unionRequest != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFF1F5F3), borderRadius: BorderRadius.circular(8)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Αίτηση για: ${p.unionRequest!['union_name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    [
                      p.unionRequest!['city'],
                      p.unionRequest!['region'],
                      p.unionRequest!['address'],
                      p.unionRequest!['union_email'],
                      p.unionRequest!['union_phone'],
                    ].whereType<String>().where((e) => e.isNotEmpty).join(' · '),
                    style: const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ]),
              ),
            ],
          ]),
          if (actions.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: actions),
          if (actions.isEmpty && p.status == 'pending' && !canApprove)
            const Text('Την αίτηση την εγκρίνει η Ένωση', style: TextStyle(fontSize: 13, color: AppColors.muted)),
        ]),
      ),
    );
  }
}

/// Πίνακας διαχειριστή Ένωσης: εγκρίνει σωματεία και διαιτητές της Ένωσής του.
class _UnionDashboard extends StatelessWidget {
  const _UnionDashboard({required this.me, required this.onLogout});
  final Profile me;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 5,
        child: Scaffold(
          backgroundColor: AppColors.ground,
          appBar: AppBar(
            backgroundColor: AppColors.brand,
            foregroundColor: Colors.white,
            toolbarHeight: 72,
            title: Row(children: [
              InkWell(onTap: () => context.go('/'), child: const Logo()),
              const SizedBox(width: 16),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(6)),
                  child: Text(upperGr(me.unionName ?? 'Ένωση'),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.brand, letterSpacing: 0.5)),
                ),
              ),
            ]),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: TextButton.icon(
                  onPressed: onLogout,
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
              tabs: [Tab(text: 'Μέλη Ένωσης'), Tab(text: 'Διοργανώσεις'), Tab(text: 'Αιτήσεις'), Tab(text: 'Σωματεία'), Tab(text: 'Διαιτητές')],
            ),
          ),
          body: TabBarView(children: [
            _Members(unionId: me.unionId!),
            CompetitionsTab(unionId: me.unionId!),
            const _Users(
              title: 'Αιτήσεις',
              sections: [
                ('Σωματεία', {'club_admin'}),
                ('Διαιτητές', {'referee'}),
              ],
              pendingOnly: true,
              approveRoles: {'club_admin', 'referee'},
              manageRoles: {'club_admin', 'referee'},
            ),
            const _Users(
              title: 'Σωματεία',
              sections: [('', {'club_admin'})],
              pendingOnly: false,
              searchable: true,
              approveRoles: {'club_admin', 'referee'},
              manageRoles: {'club_admin', 'referee'},
            ),
            const _Users(
              title: 'Διαιτητές',
              sections: [('', {'referee'})],
              pendingOnly: false,
              searchable: true,
              approveRoles: {'club_admin', 'referee'},
              manageRoles: {'club_admin', 'referee'},
            ),
          ]),
        ),
      );
}

class _Unions extends StatelessWidget {
  const _Unions();
  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: Repo.unionInfos(),
        builder: (context, snap) => _page([
          Text('Ενώσεις', style: display(26, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('Κάθε Ένωση δημιουργείται όταν εγκρίνεις την αίτηση του προέδρου της.', style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          if (!snap.hasData) const Center(child: CircularProgressIndicator()),
          if (snap.hasData && snap.data!.isEmpty) const Text('Δεν υπάρχει ακόμα καμία Ένωση.', style: TextStyle(color: AppColors.muted)),
          for (final u in snap.data ?? <UnionInfo>[])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    [if (u.president != null) 'Πρόεδρος: ${u.president}', u.city, u.region].whereType<String>().where((e) => e.isNotEmpty).join(' · '),
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ]),
              ),
            ),
        ]),
      );
}

/// Μέλη Ένωσης (ΔΣ, υπάλληλοι). Ο πρόεδρος τα προσθέτει και ορίζει ποιοι έχουν πρόσβαση στη διαχείριση.
class _Members extends StatefulWidget {
  const _Members({required this.unionId});
  final String unionId;
  @override
  State<_Members> createState() => _MembersState();
}

class _MembersState extends State<_Members> {
  late Future<List<UnionMember>> _future = Repo.members(widget.unionId);
  static const titles = ['Αντιπρόεδρος', 'Γενικός Γραμματέας', 'Ταμίας', 'Μέλος ΔΣ', 'Υπάλληλος'];

  void _reload() => setState(() => _future = Repo.members(widget.unionId));

  Future<void> _add() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();
    var title = titles.first;
    var access = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Νέο μέλος Ένωσης'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'Ονοματεπώνυμο')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: title,
                  decoration: const InputDecoration(labelText: 'Θέση'),
                  items: [for (final t in titles) DropdownMenuItem(value: t, child: Text(t))],
                  onChanged: (v) => set(() => title = v!),
                ),
                const SizedBox(height: 12),
                TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
                const SizedBox(height: 12),
                TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Τηλέφωνο')),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: access,
                  onChanged: (v) => set(() => access = v ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Πρόσβαση στη διαχείριση της Ένωσης'),
                  subtitle: const Text('Χρειάζεται email. Μόλις κάνει εγγραφή στο Amatero με αυτό το email, μπαίνει κατευθείαν στο dashboard της Ένωσης.'),
                ),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Ακύρωση')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Αποθήκευση')),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    if (access && email.text.trim().isEmpty) {
      if (mounted) showMessage(context, 'Για πρόσβαση στη διαχείριση χρειάζεται email.');
      return;
    }
    try {
      await Repo.addMember(widget.unionId, name: name.text.trim(), title: title, email: email.text.trim(), phone: phone.text.trim(), canManage: access);
      _reload();
    } catch (_) {
      if (mounted) showMessage(context, 'Δεν αποθηκεύτηκε. Ίσως υπάρχει ήδη μέλος με αυτό το email.');
    }
  }

  Future<void> _delete(UnionMember m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Αφαίρεση μέλους'),
        content: Text('Να αφαιρεθεί ο/η ${m.fullName} από τα μέλη της Ένωσης;'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Ακύρωση')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Αφαίρεση')),
        ],
      ),
    );
    if (ok != true) return;
    await Repo.deleteMember(m.id);
    _reload();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _future,
        builder: (context, snap) => _page([
          Row(children: [
            Expanded(child: Text('Μέλη Ένωσης', style: display(26, weight: FontWeight.w700))),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(160, 44)),
              onPressed: _add,
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Νέο μέλος'),
            ),
          ]),
          const SizedBox(height: 16),
          if (!snap.hasData) const Center(child: CircularProgressIndicator()),
          for (final m in snap.data ?? <UnionMember>[])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m.fullName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text([m.title, m.email, m.phone].whereType<String>().where((e) => e.isNotEmpty).join(' · '), style: const TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 4),
                      Text(
                        m.canManage ? (m.hasAccount ? 'Έχει πρόσβαση στη διαχείριση' : 'Πρόσβαση: περιμένει να κάνει εγγραφή με αυτό το email') : 'Χωρίς πρόσβαση στη διαχείριση',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ]),
                  ),
                  if (m.title != 'Πρόεδρος')
                    IconButton(tooltip: 'Αφαίρεση μέλους', onPressed: () => _delete(m), icon: const Icon(Icons.delete_outline)),
                ]),
              ),
            ),
        ]),
      );
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.label, required this.icon, required this.count, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.brand : Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: 150,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? AppColors.brand : AppColors.line),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 22, color: selected ? AppColors.accent : AppColors.brand),
              const SizedBox(height: 10),
              Text('$count', style: display(24, weight: FontWeight.w700, color: selected ? Colors.white : AppColors.ink)),
              Text(label,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: selected ? const Color(0xD9FFFFFF) : AppColors.muted)),
            ]),
          ),
        ),
      );
}

/// Κάρτες χρηστών σε πλέγμα: 3 στήλες σε υπολογιστή, 2 σε tablet, 1 σε κινητό.
class _UserGrid extends StatelessWidget {
  const _UserGrid({required this.cards});
  final List<_UserCard> cards;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        const gap = 12.0;
        final cols = box.maxWidth >= 960 ? 3 : (box.maxWidth >= 620 ? 2 : 1);
        final w = (box.maxWidth - gap * (cols - 1)) / cols;
        final rows = <Widget>[];
        for (var i = 0; i < cards.length; i += cols) {
          final chunk = cards.sublist(i, (i + cols).clamp(0, cards.length));
          rows.add(Padding(
            padding: const EdgeInsets.only(bottom: gap),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var j = 0; j < cols; j++) ...[
                  if (j > 0) const SizedBox(width: gap),
                  SizedBox(width: w, child: j < chunk.length ? _GridCard(card: chunk[j]) : const SizedBox()),
                ],
              ]),
            ),
          ));
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
      });
}

class _GridCard extends StatelessWidget {
  const _GridCard({required this.card});
  final _UserCard card;

  @override
  Widget build(BuildContext context) {
    final p = card.p;
    final club = p.role == 'club_admin';
    final req = p.clubRequest;
    final title = club ? (p.clubName ?? req?['club_name'] as String? ?? 'Σωματείο') : (p.fullName ?? p.email);
    final statusColor = switch (p.status) {
      'approved' => const Color(0xFF2E9E5B),
      'pending' => const Color(0xFFE0A100),
      _ => const Color(0xFFD64545),
    };
    final facts = club
        ? [
            if (req?['founded_year'] != null) ('Ίδρυση', '${req!['founded_year']}'),
            if ((p.clubCity ?? req?['city']) != null) ('Έδρα', (p.clubCity ?? req?['city']) as String),
            if (req?['home_ground'] != null) ('Γήπεδο', req!['home_ground'] as String),
            if (req?['colors'] != null) ('Χρώματα', req!['colors'] as String),
          ]
        : [
            if (p.licenseNo?.isNotEmpty == true) ('Δίπλωμα', p.licenseNo!),
            if (p.unionName != null) ('Ένωση', p.unionName!),
          ];
    final contact = [
      if (club && req?['club_email'] != null) req!['club_email'] as String else p.email,
      if (club && req?['club_phone'] != null) req!['club_phone'] as String else if (p.phone?.isNotEmpty == true) p.phone!,
    ];
    final actions = card._actions();
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          club
              ? Crest(title, size: 44)
              : CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.brand,
                  child: Text(
                    title.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w[0]).join(),
                    style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800),
                  ),
                ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(club ? 'Πρόεδρος: ${p.fullName ?? p.email}' : 'Διαιτητής',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13), overflow: TextOverflow.ellipsis),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
            child: Text(_UserCard.statusLabels[p.status] ?? p.status,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: statusColor)),
          ),
        ]),
        const SizedBox(height: 14),
        for (final (k, v) in facts)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 72, child: Text(k, style: const TextStyle(fontSize: 13, color: AppColors.muted))),
              Expanded(child: Text(v, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)),
            ]),
          ),
        const Divider(height: 20),
        for (final c in contact)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(children: [
              Icon(c.contains('@') ? Icons.mail_outline : Icons.phone_outlined, size: 16, color: AppColors.muted),
              const SizedBox(width: 8),
              Expanded(child: Text(c, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)),
            ]),
          ),
        const Spacer(),
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ]),
    );
  }
}


/// Club presidents, coaches and players work in the club area (/club/),
/// which shares the signed-in session with the main site.
class _ClubRedirect extends StatefulWidget {
  const _ClubRedirect({required this.onLogout});
  final VoidCallback onLogout;
  @override
  State<_ClubRedirect> createState() => _ClubRedirectState();
}

class _ClubRedirectState extends State<_ClubRedirect> {
  static final _url = Uri.base.resolve('/club/');

  void _open() => launchUrl(_url, webOnlyWindowName: '_self');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const SiteHeader(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Μεταφορά στο σωματείο σου…', style: display(26, weight: FontWeight.w700)),
                const SizedBox(height: 24),
                FilledButton(onPressed: _open, child: const Text('Άνοιγμα σωματείου')),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: widget.onLogout, child: const Text('Αποσύνδεση')),
              ]),
            ),
          ),
        ),
      );
}
