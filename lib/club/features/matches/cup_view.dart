import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';
import 'cup_timeline.dart';
import 'standings_table.dart';
import '../../shared/widgets/team_crest.dart';
import '../../core/club_context.dart';

/// The cup: phase A and phase B (one league, one round, everyone plays
/// everyone once), then the Final 4 with one team already in and the top 3
/// of the table.
class CupView extends ConsumerStatefulWidget {
  const CupView({super.key, required this.matches});

  /// Our cup matches (any season; this view shows the current one).
  final List<FootballMatch> matches;

  @override
  ConsumerState<CupView> createState() => _CupViewState();
}

class _CupViewState extends ConsumerState<CupView> {
  CupPhase? _phase;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final season = seasonOf(DateTime.now());
    final ours = widget.matches
        .where((m) => m.season.isEmpty || m.season == season)
        .toList();
    final others = (ref.watch(cupResultsProvider).value ?? const <CupResult>[])
        .where((r) => r.season == season)
        .toList();
    final seed = ref.watch(finalFourSeedProvider).value;
    final teams = ref.watch(teamsProvider).value ?? const <Team>[];
    final us = teams.firstWhere(
      (t) => t.isUs,
      orElse: () => Team(id: 'us', name: ourClubName(), isUs: true),
    );

    if (ours.isEmpty && others.isEmpty && seed == null) {
      return EmptyNote(l.noCupMatches);
    }

    final table = computeCupTable(us: us, ourMatches: ours, others: others);
    final phase = _phase ?? _currentPhase(ours, others);
    CupPhase phaseOf(FootballMatch m) => m.cupPhase ?? CupPhase.phaseA;
    final ourInPhase = ours.where((m) => phaseOf(m) == phase).toList()
      ..sort((a, b) => a.kickoff.compareTo(b.kickoff));
    final othersInPhase = others.where((r) => r.phase == phase).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        SegmentedButton<CupPhase>(
          key: const Key('cupPhases'),
          showSelectedIcon: false,
          segments: [
            for (final p in CupPhase.values)
              ButtonSegment(value: p, label: Text(p.label(l))),
          ],
          selected: {phase},
          onSelectionChanged: (s) => setState(() => _phase = s.first),
        ),
        if (phase.isLeaguePhase) ...[
          SectionHeader(title: l.cupTable),
          if (table.isEmpty)
            EmptyNote(l.noStandings)
          else ...[
            StandingsTable(rows: table, qualifyTop: finalFourQualifiers),
            const SizedBox(height: 6),
            Text(
              l.cupTableHint,
              style: context.text.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ],
        ] else ...[
          SectionHeader(title: l.cupFinalFour),
          _FinalFourCard(
            seed: seed,
            table: table,
            finished: _leaguePhaseFinished(table),
          ),
        ],
        SectionHeader(title: l.cupOurMatches),
        CupTimeline(matches: ourInPhase, emptyText: l.cupNoMatchesInPhase),
        if (othersInPhase.isNotEmpty) ...[
          SectionHeader(title: l.cupOtherResults),
          CupResultsList(results: othersInPhase),
        ],
      ],
    );
  }

  /// The phase of our next cup match, otherwise the latest phase that has
  /// any match.
  static CupPhase _currentPhase(
    List<FootballMatch> ours,
    List<CupResult> others,
  ) {
    final upcoming = ours.where((m) => !m.isPlayed).toList()
      ..sort((a, b) => a.kickoff.compareTo(b.kickoff));
    if (upcoming.isNotEmpty) return upcoming.first.cupPhase ?? CupPhase.phaseA;
    final used = {
      for (final m in ours) m.cupPhase ?? CupPhase.phaseA,
      for (final r in others) r.phase,
    };
    for (final p in CupPhase.values.reversed) {
      if (used.contains(p)) return p;
    }
    return CupPhase.phaseA;
  }

  /// Everyone has played everyone once.
  static bool _leaguePhaseFinished(List<StandingRow> table) =>
      table.length > finalFourQualifiers &&
      table.every((r) => r.played >= table.length - 1);
}

class _FinalFourCard extends StatelessWidget {
  const _FinalFourCard({
    required this.seed,
    required this.table,
    required this.finished,
  });

  final Team? seed;
  final List<StandingRow> table;
  final bool finished;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final anyPlayed = table.any((r) => r.played > 0);

    Widget slot({
      required String? team,
      String? teamId,
      required String subtitle,
      required bool isUs,
      Key? key,
    }) => ListTile(
      key: key,
      leading: team == null
          ? const Icon(Icons.emoji_events_outlined, color: AppColors.neutral)
          : TeamCrest(teamId: teamId, name: team, isUs: isUs, size: 36),
      title: Text(
        team ?? l.finalFourTbd,
        style: TextStyle(
          fontWeight: isUs ? FontWeight.w800 : FontWeight.w600,
          color: team == null
              ? AppColors.muted
              : isUs
              ? AppColors.blue
              : null,
        ),
      ),
      subtitle: Text(subtitle),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Column(
            children: [
              slot(
                key: const Key('finalFourSeed'),
                team: seed?.name,
                teamId: seed?.id,
                subtitle: l.finalFourSeeded,
                isUs: seed?.isUs ?? false,
              ),
              for (var i = 0; i < finalFourQualifiers; i++) ...[
                const Divider(indent: 16, endIndent: 16),
                slot(
                  key: Key('finalFourPlace${i + 1}'),
                  team: anyPlayed && i < table.length ? table[i].team : null,
                  teamId: anyPlayed && i < table.length
                      ? table[i].teamId
                      : null,
                  subtitle: l.finalFourPlace(i + 1),
                  isUs: anyPlayed && i < table.length && table[i].isUs,
                ),
              ],
            ],
          ),
        ),
        if (anyPlayed && !finished) ...[
          const SizedBox(height: 6),
          Text(
            l.finalFourProvisional,
            style: context.text.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
      ],
    );
  }
}

/// Matches between two other teams, in the order they were entered.
/// Matches between two other teams: cup ([CupResult]) or league
/// ([LeagueResult]).
class CupResultsList extends StatelessWidget {
  const CupResultsList({super.key, required this.results, this.onTap});

  final List<TeamsResult> results;

  /// Admin: opens the result for editing.
  final void Function(TeamsResult result)? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < results.length; i++) ...[
            if (i > 0) const Divider(indent: 16, endIndent: 16),
            _CupResultTile(
              result: results[i],
              onTap: onTap == null ? null : () => onTap!(results[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _CupResultTile extends StatelessWidget {
  const _CupResultTile({required this.result, this.onTap});

  final TeamsResult result;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final kickoff = result.kickoff;
    return ListTile(
      onTap: onTap,
      title: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          TeamLabel(
            teamId: result.homeTeamId,
            name: result.homeTeam,
            size: 22,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const Text('–', style: TextStyle(fontWeight: FontWeight.w600)),
          TeamLabel(
            teamId: result.awayTeamId,
            name: result.awayTeam,
            size: 22,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
      subtitle: Text(
        kickoff == null
            ? result.roundLabel
            : '${result.roundLabel} · ${context.formatShortDate(kickoff)}',
      ),
      trailing: Text(
        result.scoreLabel ?? '–',
        style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }
}
