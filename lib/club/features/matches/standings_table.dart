import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/team_crest.dart';

/// # ΟΜΑΔΑ Α Ν Ι Η Β, with our row highlighted.
class StandingsTable extends StatelessWidget {
  const StandingsTable({super.key, required this.rows, this.qualifyTop = 0});

  final List<StandingRow> rows;

  /// Marks the first [qualifyTop] rows as going through (cup → Final 4).
  final int qualifyTop;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (rows.isEmpty) return EmptyNote(l.noStandings);
    final header = context.text.labelSmall?.copyWith(
      color: AppColors.muted,
      fontWeight: FontWeight.w700,
    );

    return Card(
      child: Column(
        children: [
          _Row(
            style: header,
            cells: [
              l.standingsPos,
              l.standingsTeam,
              l.standingsPlayed,
              l.standingsWon,
              l.standingsDrawn,
              l.standingsLost,
              l.standingsPoints,
            ],
          ),
          const Divider(),
          for (final r in rows)
            _Row(
              key: ValueKey('standing_${r.teamId}'),
              highlighted: r.isUs,
              crest: TeamCrest(
                teamId: r.teamId,
                name: r.team,
                isUs: r.isUs,
                size: 22,
              ),
              qualifies: r.position <= qualifyTop,
              style: context.text.bodyMedium?.copyWith(
                fontWeight: r.isUs ? FontWeight.w800 : FontWeight.w500,
                color: r.isUs ? AppColors.blue : AppColors.text,
              ),
              cells: [
                '${r.position}',
                r.team,
                '${r.played}',
                // Unknown when only played + points were typed in.
                r.hasBreakdown ? '${r.won}' : '–',
                r.hasBreakdown ? '${r.drawn}' : '–',
                r.hasBreakdown ? '${r.lost}' : '–',
                '${r.points}',
              ],
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.cells,
    required this.style,
    this.highlighted = false,
    this.qualifies = false,
    this.crest,
  });

  final List<String> cells;

  /// Shown before the team name.
  final Widget? crest;
  final TextStyle? style;
  final bool highlighted;
  final bool qualifies;

  @override
  Widget build(BuildContext context) {
    Widget cell(String text, {double width = 30}) => SizedBox(
      width: width,
      child: Text(text, textAlign: TextAlign.center, style: style),
    );

    return Container(
      decoration: BoxDecoration(
        color: highlighted ? AppColors.blue.withValues(alpha: 0.08) : null,
        border: qualifies
            ? const Border(left: BorderSide(color: AppColors.success, width: 4))
            : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      child: Row(
        children: [
          cell(cells[0], width: 28),
          const SizedBox(width: 4),
          if (crest != null) ...[crest!, const SizedBox(width: 8)],
          Expanded(
            child: Text(
              cells[1],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          for (final value in cells.skip(2)) cell(value),
        ],
      ),
    );
  }
}
