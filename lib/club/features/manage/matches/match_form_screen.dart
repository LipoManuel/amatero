import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/labels.dart';
import '../../../shared/widgets/common.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';
import '../../../shared/widgets/team_crest.dart';
import '../../../core/club_context.dart';

/// Admin: create ([match] null) or edit a fixture.
class MatchFormScreen extends ConsumerStatefulWidget {
  const MatchFormScreen({super.key, this.match});

  final FootballMatch? match;

  @override
  ConsumerState<MatchFormScreen> createState() => _MatchFormScreenState();
}

class _MatchFormScreenState extends ConsumerState<MatchFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late var _competition = widget.match?.competition ?? Competition.league;
  late var _cupPhase = widget.match?.cupPhase ?? CupPhase.phaseA;
  late final _round = TextEditingController(text: widget.match?.roundLabel);
  late final _season = TextEditingController(
    text: (widget.match?.season.isNotEmpty ?? false)
        ? widget.match!.season
        : seasonOf(DateTime.now()),
  );
  late String? _opponentId = widget.match?.opponentId;
  late var _isHome = widget.match?.isHome ?? true;
  late final _venue = TextEditingController(
    text: widget.match?.venue ?? ourHomeGround(),
  );
  late DateTime _date;
  late TimeOfDay _kickoff;
  TimeOfDay? _meet;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    final m = widget.match;
    final nextWeek = DateTime.now().add(const Duration(days: 7));
    _date = m == null
        ? DateTime(nextWeek.year, nextWeek.month, nextWeek.day)
        : DateTime(m.kickoff.year, m.kickoff.month, m.kickoff.day);
    _kickoff = m == null
        ? const TimeOfDay(hour: 16, minute: 0)
        : TimeOfDay.fromDateTime(m.kickoff);
    _meet = m?.meetTime == null ? null : TimeOfDay.fromDateTime(m!.meetTime!);
  }

  @override
  void dispose() {
    _round.dispose();
    _season.dispose();
    _venue.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final l = context.l10n;
    final navigator = Navigator.of(context);
    final ok = await runGuarded(
      context,
      () => ref
          .read(manageActionsProvider)
          .saveMatch(
            MatchInput(
              competition: _competition,
              cupPhase: _competition == Competition.cup ? _cupPhase : null,
              season: _season.text.trim(),
              roundLabel: _round.text.trim(),
              opponentId: _opponentId!,
              isHome: _isHome,
              kickoff: atTime(_date, _kickoff),
              venue: _venue.text.trim().isEmpty ? null : _venue.text.trim(),
              meetTime: _meet == null ? null : atTime(_date, _meet!),
            ),
            id: widget.match?.id,
          ),
      success: l.saved,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String? required(String? v) =>
        (v ?? '').trim().isEmpty ? l.loginRequiredField : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.match == null ? l.matchNew : l.matchEdit),
      ),
      body: AsyncValueView(
        value: ref.watch(teamsProvider),
        builder: (teams) {
          final opponents = teams.where((t) => !t.isUs).toList();
          if (opponents.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: EmptyNote(l.noOpponentsYet),
            );
          }
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                SegmentedButton<Competition>(
                  showSelectedIcon: false,
                  segments: [
                    for (final c in Competition.values)
                      ButtonSegment(value: c, label: Text(c.label(l))),
                  ],
                  selected: {_competition},
                  onSelectionChanged: (s) =>
                      setState(() => _competition = s.first),
                ),
                if (_competition == Competition.cup) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<CupPhase>(
                    key: const Key('fieldCupPhase'),
                    initialValue: _cupPhase,
                    decoration: InputDecoration(labelText: l.fieldCupPhase),
                    items: [
                      for (final p in CupPhase.values)
                        DropdownMenuItem(value: p, child: Text(p.label(l))),
                    ],
                    onChanged: (v) => setState(() => _cupPhase = v!),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _round,
                        decoration: InputDecoration(labelText: l.fieldRound),
                        validator: required,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _season,
                        decoration: InputDecoration(labelText: l.fieldSeason),
                        validator: required,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: opponents.any((t) => t.id == _opponentId)
                      ? _opponentId
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.fieldOpponent),
                  items: [
                    for (final t in opponents)
                      DropdownMenuItem(
                        value: t.id,
                        child: TeamLabel(team: t, name: t.name),
                      ),
                  ],
                  onChanged: (v) => setState(() => _opponentId = v),
                  validator: (v) => v == null ? l.loginRequiredField : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.homeGame),
                  value: _isHome,
                  onChanged: (v) => setState(() => _isHome = v),
                ),
                PickerField(
                  label: l.fieldDate,
                  value: context.formatLongDate(_date),
                  onTap: () async {
                    final picked = await pickDate(context, _date);
                    if (picked != null) setState(() => _date = picked);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: PickerField(
                        label: l.fieldStart,
                        value: _kickoff.format(context),
                        icon: Icons.schedule_rounded,
                        onTap: () async {
                          final picked = await pickTime(context, _kickoff);
                          if (picked != null) setState(() => _kickoff = picked);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PickerField(
                        label: l.fieldMeetTime,
                        value: _meet?.format(context) ?? '—',
                        icon: Icons.groups_outlined,
                        onTap: () async {
                          final picked = await pickTime(
                            context,
                            _meet ??
                                TimeOfDay(
                                  hour: (_kickoff.hour - 1) % 24,
                                  minute: _kickoff.minute,
                                ),
                          );
                          if (picked != null) setState(() => _meet = picked);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _venue,
                  decoration: InputDecoration(labelText: l.fieldVenue),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(l.save),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
