import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/widgets/common.dart';
import '../../matches/cup_view.dart';
import '../../matches/score_sheet.dart';
import '../../matches/standings_table.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';
import '../../../shared/widgets/team_crest.dart';

/// Admin: the league table. Either typed in by hand, or (migration 0014) a
/// starting table — e.g. after the first round, maybe only played + points —
/// that keeps counting by itself: our league matches and the other teams'
/// results after the chosen day are added on top.
class StandingsEditorScreen extends ConsumerWidget {
  const StandingsEditorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final season = seasonOf(DateTime.now());
    final rows = ref.watch(standingsProvider).value ?? const <StandingRow>[];
    final teams = ref.watch(teamsProvider).value ?? const <Team>[];
    final baseline = ref.watch(leagueBaselineProvider).value;
    final counting = baseline != null;
    final inTable = rows.map((r) => r.teamId).toSet();
    final available = teams.where((t) => !inTable.contains(t.id)).toList();
    final rounds = counting
        ? leagueRoundsOf(
            season: season,
            baseline: baseline,
            teams: teams,
            matches: ref.watch(matchesProvider).value ?? const [],
            results: ref.watch(leagueResultsProvider).value ?? const [],
          )
        : const <LeagueRound>[];

    void openRound([LeagueRound? round]) {
      if (teams.where((t) => !t.isUs).length < 2) {
        context.showSnack(l.noOpponentsYet);
        return;
      }
      final next =
          rounds
              .map((r) => roundNumberOf(r.label) ?? 0)
              .fold<int>(
                rows.fold<int>(0, (n, r) => r.played > n ? r.played : n),
                (n, r) => r > n ? r : n,
              ) +
          1;
      pushForm<void>(
        context,
        _LeagueRoundForm(
          round: round,
          // Only the other teams: our match comes from Matches.
          teams: [
            // The teams of the table first, in table order.
            for (final r in rows)
              ...teams.where((t) => t.id == r.teamId && !t.isUs),
            ...teams.where((t) => !inTable.contains(t.id) && !t.isUs),
          ],
          defaultLabel: l.roundLabelDefault(next),
          // Every other team plays: half of them, without us.
          matchesPerRound:
              (((rows.isEmpty ? teams.length : rows.length) - 1) / 2)
                  .floor()
                  .clamp(1, 20),
          after: baseline?.countedUntil,
        ),
      );
    }

    return ManageListScaffold(
      title: l.standings,
      addLabel: l.standingNew,
      onAdd: () {
        if (available.isEmpty) {
          context.showSnack(l.allTeamsInTable);
          return;
        }
        pushForm<void>(
          context,
          _StandingForm(teams: available, nextPosition: rows.length + 1),
        );
      },
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Text(
            '${l.fieldSeason}: $season',
            style: context.text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    key: const Key('leagueCountSwitch'),
                    value: counting,
                    title: Text(
                      l.leagueCountTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      counting ? l.leagueCountOnHint : l.leagueCountOffHint,
                    ),
                    onChanged: (on) => runGuarded(
                      context,
                      () => ref
                          .read(manageActionsProvider)
                          .setLeagueBaseline(on ? DateTime.now() : null),
                      success: l.saved,
                    ),
                  ),
                  if (counting)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: PickerField(
                        key: const Key('leagueCountedUntil'),
                        label: l.leagueCountedUntil,
                        value: context.formatLongDate(baseline.countedUntil),
                        onTap: () async {
                          final picked = await pickDate(
                            context,
                            baseline.countedUntil,
                          );
                          if (picked == null || !context.mounted) return;
                          await runGuarded(
                            context,
                            () => ref
                                .read(manageActionsProvider)
                                .setLeagueBaseline(picked),
                            success: l.saved,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          SectionHeader(title: counting ? l.leagueBaselineHeader : l.standings),
          if (rows.isEmpty)
            EmptyNote(l.noStandings)
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0) const Divider(),
                    ListTile(
                      key: ValueKey('baseline_${rows[i].teamId}'),
                      onTap: () => pushForm<void>(
                        context,
                        _StandingForm(row: rows[i], teams: teams),
                      ),
                      leading: SizedBox(
                        width: 28,
                        child: Text(
                          '${rows[i].position}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      title: Text(
                        rows[i].team,
                        style: TextStyle(
                          fontWeight: rows[i].isUs
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: rows[i].isUs ? AppColors.blue : null,
                        ),
                      ),
                      subtitle: Text(_summary(context, rows[i])),
                      trailing: Text(
                        '${rows[i].points}',
                        style: context.text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (counting) ...[
            SectionHeader(
              title: l.leagueRoundsHeader,
              trailing: FilledButton.tonalIcon(
                key: const Key('addLeagueRound'),
                onPressed: openRound,
                icon: const Icon(Icons.add_rounded),
                label: Text(l.leagueRoundNew),
              ),
            ),
            Text(
              l.leagueRoundsHint,
              style: context.text.bodySmall?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            if (rounds.isEmpty)
              EmptyNote(l.noCupResults)
            else
              for (final round in rounds) ...[
                ListTile(
                  key: ValueKey('round_${round.label}'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  title: Text(
                    round.label,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: round.date == null
                      ? null
                      : Text(context.formatLongDate(round.date!)),
                  trailing: TextButton.icon(
                    key: ValueKey('editRound_${round.label}'),
                    onPressed: () => openRound(round),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(l.leagueRoundEdit),
                  ),
                ),
                CupResultsList(
                  results: round.matches,
                  onTap: (m) => showScoreSheet(context, m),
                ),
                const SizedBox(height: 8),
              ],
            SectionHeader(title: l.leagueTablePreview),
            StandingsTable(rows: watchLeagueTable(ref)),
          ],
        ],
      ),
    );
  }

  static String _summary(BuildContext context, StandingRow r) {
    final l = context.l10n;
    if (!r.hasBreakdown) return '${l.standingsPlayed} ${r.played}';
    return '${l.standingsPlayed} ${r.played} · '
        '${l.standingsWon} ${r.won} · '
        '${l.standingsDrawn} ${r.drawn} · '
        '${l.standingsLost} ${r.lost} · '
        '${r.goalsFor}-${r.goalsAgainst}';
  }
}

class _StandingForm extends ConsumerStatefulWidget {
  const _StandingForm({this.row, required this.teams, this.nextPosition = 1});

  final StandingRow? row;
  final List<Team> teams;
  final int nextPosition;

  @override
  ConsumerState<_StandingForm> createState() => _StandingFormState();
}

class _StandingFormState extends ConsumerState<_StandingForm> {
  final _formKey = GlobalKey<FormState>();
  late String? _teamId = widget.row?.teamId;
  late final _fields = {
    'position': TextEditingController(
      text: '${widget.row?.position ?? widget.nextPosition}',
    ),
    'played': TextEditingController(text: '${widget.row?.played ?? 0}'),
    'won': TextEditingController(text: '${widget.row?.won ?? 0}'),
    'drawn': TextEditingController(text: '${widget.row?.drawn ?? 0}'),
    'lost': TextEditingController(text: '${widget.row?.lost ?? 0}'),
    'gf': TextEditingController(text: '${widget.row?.goalsFor ?? 0}'),
    'ga': TextEditingController(text: '${widget.row?.goalsAgainst ?? 0}'),
    'points': TextEditingController(text: '${widget.row?.points ?? 0}'),
  };

  // Played and points follow the wins/draws/losses until typed in by hand
  // (e.g. a table with only played + points).
  late var _playedByHand = widget.row != null && !widget.row!.hasBreakdown;
  late var _pointsByHand =
      widget.row != null &&
      widget.row!.points != widget.row!.won * 3 + widget.row!.drawn;

  int _n(String key) => int.tryParse(_fields[key]!.text) ?? 0;
  int get _breakdown => _n('won') + _n('drawn') + _n('lost');
  int get _autoPoints => _n('won') * 3 + _n('drawn');

  void _syncTotals() {
    if (!_playedByHand) _fields['played']!.text = '$_breakdown';
    if (!_pointsByHand) _fields['points']!.text = '$_autoPoints';
    setState(() {});
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l = context.l10n;
    final navigator = Navigator.of(context);
    final team = widget.teams.firstWhere((t) => t.id == _teamId);
    final ok = await runGuarded(
      context,
      () => ref
          .read(manageActionsProvider)
          .saveStanding(
            StandingRow(
              id: widget.row?.id ?? '',
              teamId: team.id,
              team: team.name,
              isUs: team.isUs,
              position: _n('position'),
              played: _n('played'),
              won: _n('won'),
              drawn: _n('drawn'),
              lost: _n('lost'),
              goalsFor: _n('gf'),
              goalsAgainst: _n('ga'),
              points: _n('points'),
            ),
          ),
      success: l.saved,
    );
    if (ok) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget number(
      String key,
      String label, {
      ValueChanged<String>? onChanged,
      String? Function(int value)? check,
      String? helper,
    }) => TextFormField(
      key: Key('standing_$key'),
      controller: _fields[key],
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label, helperText: helper),
      onChanged: onChanged ?? (_) => _syncTotals(),
      validator: (v) {
        final n = int.tryParse(v ?? '');
        if (n == null) return l.invalidNumber;
        return check?.call(n);
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.row == null ? l.standingNew : l.standingEdit),
        actions: [
          if (widget.row != null)
            IconButton(
              tooltip: l.delete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final navigator = Navigator.of(context);
                final ok = await confirmDelete(context, name: widget.row!.team);
                if (!ok || !context.mounted) return;
                final done = await runGuarded(
                  context,
                  () => ref
                      .read(manageActionsProvider)
                      .deleteStanding(widget.row!.id),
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
            DropdownButtonFormField<String>(
              key: const Key('standing_team'),
              initialValue: _teamId,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.standingsTeam),
              items: [
                for (final t in widget.teams)
                  DropdownMenuItem(
                    value: t.id,
                    child: TeamLabel(team: t, name: t.name),
                  ),
              ],
              onChanged: widget.row == null
                  ? (v) => setState(() => _teamId = v)
                  : null,
              validator: (v) => v == null ? l.loginRequiredField : null,
            ),
            const SizedBox(height: 12),
            number('position', l.fieldStandingPosition, onChanged: (_) {}),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: number(
                    'played',
                    l.fieldPlayed,
                    onChanged: (_) => setState(() => _playedByHand = true),
                    check: (n) => n < _breakdown ? l.playedTooFew : null,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: number(
                    'points',
                    l.fieldPoints,
                    onChanged: (_) => setState(() => _pointsByHand = true),
                    helper: _n('points') == _autoPoints
                        ? null
                        : l.pointsAuto(_autoPoints),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l.standingBreakdownHint,
              style: context.text.bodySmall?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: number('won', l.standingsWon)),
                const SizedBox(width: 8),
                Expanded(child: number('drawn', l.standingsDrawn)),
                const SizedBox(width: 8),
                Expanded(child: number('lost', l.standingsLost)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: number('gf', l.fieldGoalsFor, onChanged: (_) {}),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: number('ga', l.fieldGoalsAgainst, onChanged: (_) {}),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('standing_save'),
              onPressed: _save,
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
  }
}

/// One row of the round form.
class _FixtureRow {
  _FixtureRow({
    this.homeId,
    this.awayId,
    int? homeScore,
    int? awayScore,
    this.resultId,
  }) : homeScore = TextEditingController(text: homeScore?.toString() ?? ''),
       awayScore = TextEditingController(text: awayScore?.toString() ?? '');

  String? homeId;
  String? awayId;
  final TextEditingController homeScore;
  final TextEditingController awayScore;
  final String? resultId;

  /// Unique per row, so the fields keep their state when a row is removed.
  final key = UniqueKey();

  bool get isEmpty =>
      homeId == null &&
      awayId == null &&
      homeScore.text.isEmpty &&
      awayScore.text.isEmpty;

  void dispose() {
    homeScore.dispose();
    awayScore.dispose();
  }
}

/// A whole league round: every match with its score, saved in one go. The
/// table updates as soon as it is saved.
class _LeagueRoundForm extends ConsumerStatefulWidget {
  const _LeagueRoundForm({
    this.round,
    required this.teams,
    required this.defaultLabel,
    required this.matchesPerRound,
    this.after,
  });

  final LeagueRound? round;
  final List<Team> teams;
  final String defaultLabel;

  /// Empty rows of a new round (half the teams of the table).
  final int matchesPerRound;

  /// The baseline day: a round on or before it would not count.
  final DateTime? after;

  @override
  ConsumerState<_LeagueRoundForm> createState() => _LeagueRoundFormState();
}

class _LeagueRoundFormState extends ConsumerState<_LeagueRoundForm> {
  final _formKey = GlobalKey<FormState>();
  late final _label = TextEditingController(
    text: widget.round?.label ?? widget.defaultLabel,
  );
  late DateTime _date = widget.round?.date ?? DateTime.now();
  late final List<_FixtureRow> _rows = widget.round == null
      ? [for (var i = 0; i < widget.matchesPerRound; i++) _FixtureRow()]
      : [
          // Our match is shown in the round but edited in Matches.
          for (final r in widget.round!.matches.whereType<LeagueResult>())
            _FixtureRow(
              homeId: r.homeTeamId,
              awayId: r.awayTeamId,
              homeScore: r.homeScore,
              awayScore: r.awayScore,
              resultId: r.id,
            ),
        ];
  final _removedResultIds = <String>[];
  var _busy = false;

  @override
  void dispose() {
    _label.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  /// How many rows use [teamId].
  int _uses(String teamId) =>
      _rows.where((r) => r.homeId == teamId || r.awayId == teamId).length;

  Future<void> _save() async {
    final l = context.l10n;
    if (!_formKey.currentState!.validate()) return;
    final filled = _rows.where((r) => !r.isEmpty).toList();
    if (filled.isEmpty) {
      context.showSnack(l.leagueRoundEmpty);
      return;
    }
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final ok = await runGuarded(
      context,
      () => ref
          .read(manageActionsProvider)
          .saveLeagueRound(
            LeagueRoundInput(
              season: seasonOf(_date),
              roundLabel: _label.text.trim(),
              date: DateTime(_date.year, _date.month, _date.day),
              fixtures: [
                for (final r in filled)
                  LeagueFixtureInput(
                    homeTeamId: r.homeId!,
                    awayTeamId: r.awayId!,
                    homeScore: int.tryParse(r.homeScore.text),
                    awayScore: int.tryParse(r.awayScore.text),
                    resultId: r.resultId,
                  ),
              ],
              removedResultIds: [
                ..._removedResultIds,
                // Rows emptied by hand.
                for (final r in _rows)
                  if (r.isEmpty && r.resultId != null) r.resultId!,
              ],
            ),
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
    final after = widget.after;
    final tooEarly =
        after != null &&
        !LeagueBaseline(season: '', countedUntil: after).counts(_date);

    Widget team(_FixtureRow row, bool home, int index) {
      final value = home ? row.homeId : row.awayId;
      return DropdownButtonFormField<String>(
        key: Key('round_${index}_${home ? 'home' : 'away'}'),
        initialValue: widget.teams.any((t) => t.id == value) ? value : null,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: home ? l.fieldHomeTeam : l.fieldAwayTeam,
        ),
        items: [
          for (final t in widget.teams)
            DropdownMenuItem(
              value: t.id,
              child: TeamLabel(team: t, name: t.name),
            ),
        ],
        onChanged: (v) => setState(() {
          if (home) {
            row.homeId = v;
          } else {
            row.awayId = v;
          }
        }),
        validator: (v) {
          if (row.isEmpty) return null;
          if (v == null) return l.loginRequiredField;
          if (row.homeId == row.awayId) return l.cupSameTeam;
          if (_uses(v) > 1) return l.leagueRoundTeamTwice;
          return null;
        },
      );
    }

    Widget score(_FixtureRow row, bool home, int index) => TextFormField(
      key: Key('round_${index}_${home ? 'homeScore' : 'awayScore'}'),
      controller: home ? row.homeScore : row.awayScore,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: home ? l.fieldHomeScore : l.fieldAwayScore,
      ),
      onChanged: (_) => setState(() {}),
      validator: (_) => row.homeScore.text.isEmpty != row.awayScore.text.isEmpty
          ? l.cupScoreBoth
          : null,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.round == null ? l.leagueRoundNew : widget.round!.label,
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              key: const Key('round_label'),
              controller: _label,
              decoration: InputDecoration(labelText: l.fieldRound),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? l.loginRequiredField : null,
            ),
            const SizedBox(height: 12),
            PickerField(
              label: l.fieldDate,
              value: context.formatLongDate(_date),
              onTap: () async {
                final picked = await pickDate(context, _date);
                if (picked != null) setState(() => _date = picked);
              },
            ),
            if (tooEarly) ...[
              const SizedBox(height: 8),
              Text(
                l.leagueResultTooEarly,
                style: context.text.bodySmall?.copyWith(
                  color: AppColors.danger,
                ),
              ),
            ],
            const SizedBox(height: 8),
            for (var i = 0; i < _rows.length; i++)
              Card(
                key: _rows[i].key,
                margin: const EdgeInsets.only(top: 12),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.leagueRoundMatch(i + 1),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: l.delete,
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(() {
                              final row = _rows.removeAt(i);
                              if (row.resultId != null) {
                                _removedResultIds.add(row.resultId!);
                              }
                              row.dispose();
                            }),
                          ),
                        ],
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: team(_rows[i], true, i)),
                          const SizedBox(width: 8),
                          Expanded(flex: 2, child: score(_rows[i], true, i)),
                          const SizedBox(width: 8),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: team(_rows[i], false, i)),
                          const SizedBox(width: 8),
                          Expanded(flex: 2, child: score(_rows[i], false, i)),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('round_addMatch'),
              onPressed: () => setState(() => _rows.add(_FixtureRow())),
              icon: const Icon(Icons.add_rounded),
              label: Text(l.leagueRoundAddMatch),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('round_save'),
              onPressed: _busy ? null : _save,
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
  }
}
