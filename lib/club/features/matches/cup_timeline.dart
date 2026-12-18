import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/team_crest.dart';

/// The cup run as a vertical timeline, oldest round first.
class CupTimeline extends StatelessWidget {
  const CupTimeline({super.key, required this.matches, this.emptyText});

  final List<FootballMatch> matches;

  /// Shown when there are no matches (default: no cup matches yet).
  final String? emptyText;

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) {
      return EmptyNote(emptyText ?? context.l10n.noCupMatches);
    }
    return PaddedCard(
      padding: const EdgeInsets.fromLTRB(12, 16, 16, 8),
      child: Column(
        children: [
          for (var i = 0; i < matches.length; i++)
            _TimelineEntry(match: matches[i], isLast: i == matches.length - 1),
        ],
      ),
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({required this.match, required this.isLast});

  final FootballMatch match;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final result = match.result;
    final color = result?.color ?? AppColors.blue;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: result == null ? AppColors.white : color,
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 3),
                  ),
                  child: result == null
                      ? null
                      : Icon(
                          result == MatchResult.loss
                              ? Icons.close_rounded
                              : Icons.check_rounded,
                          size: 12,
                          color: AppColors.white,
                        ),
                ),
                if (!isLast)
                  Expanded(child: Container(width: 2, color: AppColors.border)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    match.roundLabel,
                    style: context.text.labelMedium?.copyWith(
                      color: AppColors.blue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      TeamCrest(
                        teamId: match.opponentId,
                        name: match.opponent,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          l.versus(match.opponent),
                          style: context.text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    context.formatShortDate(match.kickoff),
                    style: context.text.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (match.isPlayed)
            Text(
              match.scoreLabel!,
              style: context.text.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            )
          else
            Align(
              alignment: Alignment.topRight,
              child: Pill(
                label: context.formatTime(match.kickoff),
                color: AppColors.blue,
              ),
            ),
        ],
      ),
    );
  }
}
