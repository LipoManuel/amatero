import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/labels.dart';
import '../../../shared/widgets/common.dart';
import '../../matches/cup_view.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';
import '../../../shared/widgets/team_crest.dart';

/// Admin: the team already in the Final 4 and the results of the matches
/// between other teams. Our own cup matches are managed in Matches.
class CupAdminScreen extends ConsumerWidget {
  const CupAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final season = seasonOf(DateTime.now());
    final teams = ref.watch(teamsProvider).value ?? const <Team>[];
    final seed = ref.watch(finalFourSeedProvider).value;
    final results = (ref.watch(cupResultsProvider).value ?? const <CupResult>[])
        .where((r) => r.season == season)
        .toList();
    final opponents = teams.where((t) => !t.isUs).toList();

    return ManageListScaffold(
      title: l.manageCup,
      addLabel: l.cupResultNew,
      onAdd: () {
        if (opponents.length < 2) {
          context.showSnack(l.noOpponentsYet);
          return;
        }
        pushForm<void>(context, _CupResultForm(teams: opponents));
      },
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Text(
            '${l.fieldSeason}: $season',
            style: context.text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            key: ValueKey('seed_${seed?.id}'),
            initialValue: seed?.id,
            isExpanded: true,
            decoration: InputDecoration(labelText: l.finalFourSeedField),
            items: [
              DropdownMenuItem(value: null, child: Text(l.noneOption)),
              for (final t in teams)
                DropdownMenuItem(
                  value: t.id,
                  child: TeamLabel(team: t, name: t.name),
                ),
            ],
            onChanged: (v) => runGuarded(
              context,
              () => ref.read(manageActionsProvider).setFinalFourSeed(v),
              success: l.saved,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l.cupResultsHint,
            style: context.text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          for (final phase in CupPhase.values) ...[
            SectionHeader(title: phase.label(l)),
            if (results.where((r) => r.phase == phase).isEmpty)
              EmptyNote(l.noCupResults)
            else
              CupResultsList(
                results: results.where((r) => r.phase == phase).toList(),
                onTap: (r) => pushForm<void>(
                  context,
                  _CupResultForm(result: r as CupResult, teams: opponents),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _CupResultForm extends ConsumerStatefulWidget {
  const _CupResultForm({this.result, required this.teams});

  final CupResult? result;

  /// The teams to pick from (our team is left out: our matches are entered
  /// in Matches).
  final List<Team> teams;

  @override
  ConsumerState<_CupResultForm> createState() => _CupResultFormState();
}

class _CupResultFormState extends ConsumerState<_CupResultForm> {
  final _formKey = GlobalKey<FormState>();
  late var _phase = widget.result?.phase ?? CupPhase.phaseA;
  late String? _homeId = widget.result?.homeTeamId;
  late String? _awayId = widget.result?.awayTeamId;
  late final _round = TextEditingController(text: widget.result?.roundLabel);
  late final _homeScore = TextEditingController(
    text: widget.result?.homeScore?.toString() ?? '',
  );
  late final _awayScore = TextEditingController(
    text: widget.result?.awayScore?.toString() ?? '',
  );
  late DateTime? _date = widget.result?.kickoff;
  var _busy = false;

  @override
  void dispose() {
    _round.dispose();
    _homeScore.dispose();
    _awayScore.dispose();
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
          .saveCupResult(
            CupResultInput(
              season: widget.result?.season ?? seasonOf(DateTime.now()),
              phase: _phase,
              roundLabel: _round.text.trim(),
              homeTeamId: _homeId!,
              awayTeamId: _awayId!,
              kickoff: _date,
              homeScore: int.tryParse(_homeScore.text),
              awayScore: int.tryParse(_awayScore.text),
            ),
            id: widget.result?.id,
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
    String? scores(String? _) =>
        _homeScore.text.isEmpty != _awayScore.text.isEmpty
        ? l.cupScoreBoth
        : null;

    DropdownButtonFormField<String> team(
      String label,
      String? value,
      ValueChanged<String?> onChanged,
    ) => DropdownButtonFormField<String>(
      initialValue: widget.teams.any((t) => t.id == value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final t in widget.teams)
          DropdownMenuItem(
            value: t.id,
            child: TeamLabel(team: t, name: t.name),
          ),
      ],
      onChanged: onChanged,
      validator: (v) {
        if (v == null) return l.loginRequiredField;
        if (_homeId == _awayId) return l.cupSameTeam;
        return null;
      },
    );

    Widget score(TextEditingController c, String label) => TextFormField(
      controller: c,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label),
      validator: scores,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.result == null ? l.cupResultNew : l.cupResultEdit),
        actions: [
          if (widget.result != null)
            IconButton(
              tooltip: l.delete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final navigator = Navigator.of(context);
                final r = widget.result!;
                final ok = await confirmDelete(
                  context,
                  name: '${r.homeTeam} – ${r.awayTeam}',
                );
                if (!ok || !context.mounted) return;
                final done = await runGuarded(
                  context,
                  () => ref.read(manageActionsProvider).deleteCupResult(r.id),
                  success: l.deleted,
                );
                if (done) navigator.pop();
              },
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            SegmentedButton<CupPhase>(
              showSelectedIcon: false,
              segments: [
                for (final p in CupPhase.values)
                  ButtonSegment(value: p, label: Text(p.label(l))),
              ],
              selected: {_phase},
              onSelectionChanged: (s) => setState(() => _phase = s.first),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _round,
              decoration: InputDecoration(labelText: l.fieldRound),
              validator: required,
            ),
            const SizedBox(height: 12),
            team(l.fieldHomeTeam, _homeId, (v) => setState(() => _homeId = v)),
            const SizedBox(height: 12),
            team(l.fieldAwayTeam, _awayId, (v) => setState(() => _awayId = v)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: score(_homeScore, l.fieldHomeScore)),
                const SizedBox(width: 12),
                Expanded(child: score(_awayScore, l.fieldAwayScore)),
              ],
            ),
            const SizedBox(height: 12),
            PickerField(
              label: l.fieldDate,
              value: _date == null ? '—' : context.formatLongDate(_date!),
              onTap: () async {
                final picked = await pickDate(context, _date ?? DateTime.now());
                if (picked != null) setState(() => _date = picked);
              },
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _busy ? null : _save, child: Text(l.save)),
          ],
        ),
      ),
    );
  }
}
