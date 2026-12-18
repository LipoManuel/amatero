import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/team_crest.dart';
import '../../core/club_context.dart';

class ResultsList extends StatelessWidget {
  const ResultsList({super.key, required this.matches});

  final List<FootballMatch> matches;

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) return EmptyNote(context.l10n.noResults);
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < matches.length; i++) ...[
            if (i > 0) const Divider(indent: 16, endIndent: 16),
            _ResultTile(match: matches[i]),
          ],
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.match});

  final FootballMatch match;

  @override
  Widget build(BuildContext context) {
    final home = match.isHome ? ourClubName() : match.opponent;
    final away = match.isHome ? match.opponent : ourClubName();

    return ListTile(
      leading: ResultBadge(result: match.result!),
      title: Row(
        children: [
          TeamCrest(teamId: match.opponentId, name: match.opponent, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$home – $away',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      subtitle: Text(
        '${match.roundLabel} · ${context.formatShortDate(match.kickoff)}',
      ),
      trailing: Text(
        match.scoreLabel!,
        style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Ν / Ι / Η square.
class ResultBadge extends StatelessWidget {
  const ResultBadge({super.key, required this.result});

  final MatchResult result;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: result.color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        result.label(context.l10n),
        style: context.text.labelLarge?.copyWith(
          color: AppColors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
