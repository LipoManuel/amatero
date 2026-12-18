import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import 'score_sheet.dart';

/// «Αποτελέσματα αγωνιστικής»: every match of one league round, ours and the
/// other teams', as a simple ΑΓΩΝΑΣ / ΣΚΟΡ table. A dropdown picks the round:
/// its options run oldest to newest (e.g. 8 → 14), and the latest one with a
/// score is picked first. Nothing is shown before the admin
/// creates a round (Διαχείριση → Βαθμολογία → Αγωνιστικές).
class RoundResults extends ConsumerStatefulWidget {
  const RoundResults({super.key});

  @override
  ConsumerState<RoundResults> createState() => _RoundResultsState();
}

class _RoundResultsState extends ConsumerState<RoundResults> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final rounds = leagueRoundsOf(
      season: seasonOf(DateTime.now()),
      baseline: ref.watch(leagueBaselineProvider).value,
      teams: ref.watch(teamsProvider).value ?? const [],
      matches: ref.watch(matchesProvider).value ?? const [],
      results: ref.watch(leagueResultsProvider).value ?? const [],
    );
    if (rounds.isEmpty) return const SizedBox.shrink();

    final shown = rounds.firstWhere(
      (r) => r.label == _picked,
      orElse: () => rounds.firstWhere(
        (r) => r.matches.any((m) => m.scoreLabel != null),
        orElse: () => rounds.first,
      ),
    );
    final header = context.text.labelMedium?.copyWith(
      color: AppColors.muted,
      fontWeight: FontWeight.w700,
    );

    Widget row(
      String match,
      String score, {
      TextStyle? style,
      Key? key,
      VoidCallback? onTap,
    }) => InkWell(
      key: key,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(match, textAlign: TextAlign.center, style: style),
            ),
            SizedBox(
              width: 72,
              child: Text(
                score,
                textAlign: TextAlign.center,
                style: style ?? const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            if (onTap != null)
              const Icon(Icons.edit_outlined, size: 16, color: AppColors.muted),
          ],
        ),
      ),
    );
    final anyEditable = shown.matches.any((m) => canEditScore(ref, m));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.roundResults),
        DropdownButtonFormField<String>(
          key: const Key('roundResultsPicker'),
          initialValue: shown.label,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.fieldRound),
          items: [
            // Rounds come newest first; the picker lists them oldest first.
            for (final r in rounds.reversed)
              DropdownMenuItem(value: r.label, child: Text(r.label)),
          ],
          onChanged: (v) => setState(() => _picked = v),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              row(l.roundMatchHeader, l.roundScoreHeader, style: header),
              for (final m in shown.matches) ...[
                const Divider(height: 1),
                row(
                  '${m.homeTeam} – ${m.awayTeam}',
                  m.scoreLabel?.replaceAll(' – ', '-') ?? '–',
                  key: ValueKey('roundRow_${m.homeTeamId}_${m.awayTeamId}'),
                  onTap: canEditScore(ref, m)
                      ? () => showScoreSheet(context, m)
                      : null,
                ),
              ],
            ],
          ),
        ),
        if (anyEditable)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(
              l.scoreEditTapHint,
              style: context.text.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ),
      ],
    );
  }
}
