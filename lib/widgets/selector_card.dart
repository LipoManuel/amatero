import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/repo.dart';
import '../pages/competition_page.dart';
import '../theme.dart';

/// Κάρτα «Τι θέλεις να δεις;»: Ένωση, σεζόν, διοργάνωση και τρία κουμπιά.
class SelectorCard extends StatefulWidget {
  const SelectorCard({super.key, this.active, this.initialCompetitionId, this.wide = false});
  final CompetitionView? active;
  final String? initialCompetitionId;
  final bool wide;
  @override
  State<SelectorCard> createState() => _SelectorCardState();
}

class _SelectorCardState extends State<SelectorCard> {
  List<Union> _unions = [];
  List<Season> _seasons = [];
  List<Competition> _comps = [];
  String? _union, _season, _comp;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      _unions = await Repo.unions();
      _union = _unions.isEmpty ? null : _unions.first.id;
      await _loadSeasons();
      if (widget.initialCompetitionId != null && _comps.any((c) => c.id == widget.initialCompetitionId)) {
        _comp = widget.initialCompetitionId;
      }
    } catch (_) {
      _unions = [];
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadSeasons() async {
    _seasons = _union == null ? [] : await Repo.seasons(_union!);
    _season = _seasons.isEmpty ? null : _seasons.first.id;
    await _loadComps();
  }

  Future<void> _loadComps() async {
    _comps = _season == null ? [] : await Repo.competitions(_season!);
    _comp = _comps.isEmpty ? null : _comps.first.id;
  }

  Widget _drop<T>(String label, String? value, List<(String, String)> items, ValueChanged<String?> onChanged) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xCCFFFFFF))),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          items: [for (final (id, name) in items) DropdownMenuItem(value: id, child: Text(name, overflow: TextOverflow.ellipsis))],
          onChanged: items.isEmpty ? null : onChanged,
          decoration: const InputDecoration(border: OutlineInputBorder(borderSide: BorderSide.none)),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final fields = [
      _drop('Ένωση', _union, [for (final u in _unions) (u.id, u.name)], (v) async {
        _union = v;
        await _loadSeasons();
        setState(() {});
      }),
      _drop('Σεζόν', _season, [for (final s in _seasons) (s.id, s.name)], (v) async {
        _season = v;
        await _loadComps();
        setState(() {});
      }),
      _drop('Διοργάνωση', _comp, [for (final c in _comps) (c.id, c.name)], (v) => setState(() => _comp = v)),
    ];
    final buttons = [
      for (final v in CompetitionView.values) _ViewButton(view: v, active: widget.active == v, compact: widget.wide, onTap: _comp == null ? null : () => context.go('/${v.slug}?c=$_comp')),
    ];
    return Container(
      decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(16)),
      padding: const EdgeInsets.all(20),
      child: _loading
          ? const SizedBox(height: 120, child: Center(child: CircularProgressIndicator(color: AppColors.accent)))
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Τι θέλεις να δεις;', style: display(22, color: Colors.white, weight: FontWeight.w700)),
              const SizedBox(height: 16),
              if (widget.wide)
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final f in fields) ...[Expanded(child: f), if (f != fields.last) const SizedBox(width: 12)],
                ])
              else
                for (final f in fields) Padding(padding: const EdgeInsets.only(bottom: 12), child: f),
              const SizedBox(height: 8),
              if (widget.wide)
                Row(children: [for (final b in buttons) ...[Expanded(child: b), if (b != buttons.last) const SizedBox(width: 8)]])
              else
                for (final b in buttons) Padding(padding: const EdgeInsets.only(bottom: 8), child: b),
            ]),
    );
  }
}

class _ViewButton extends StatelessWidget {
  const _ViewButton({required this.view, required this.active, required this.compact, this.onTap});
  final CompetitionView view;
  final bool active, compact;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: active ? AppColors.accent : const Color(0x1AFFFFFF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: active ? Colors.transparent : const Color(0x38FFFFFF)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            height: compact ? 64 : 52,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: compact
                  ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(view.icon, color: active ? AppColors.brand : Colors.white),
                      const SizedBox(height: 4),
                      Text(view.label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: active ? AppColors.brand : Colors.white)),
                    ])
                  : Row(children: [
                      Icon(view.icon, color: active ? AppColors.brand : Colors.white),
                      const SizedBox(width: 12),
                      Expanded(child: Text(view.label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: active ? AppColors.brand : Colors.white))),
                      Icon(Icons.chevron_right, color: active ? AppColors.brand : Colors.white),
                    ]),
            ),
          ),
        ),
      );
}
