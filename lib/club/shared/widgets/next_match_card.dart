import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';
import '../context_ext.dart';
import '../labels.dart';
import 'common.dart';
import 'crest.dart';
import 'team_crest.dart';
import '../../core/club_context.dart';

/// The blue "next match" hero card used on Home and Matches.
class NextMatchCard extends StatelessWidget {
  const NextMatchCard({
    super.key,
    required this.match,
    this.onTap,
    this.footer,
  });

  final FootballMatch match;
  final VoidCallback? onTap;

  /// Extra line at the bottom, e.g. the squad call status.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final white70 = context.text.bodySmall?.copyWith(color: Colors.white70);

    final ours = _TeamSide(crest: const Crest(size: 48), name: ourClubName());
    final theirs = _TeamSide(
      crest: TeamCrest(
        teamId: match.opponentId,
        name: match.opponent,
        size: 48,
      ),
      name: match.opponent,
    );

    return Material(
      color: AppColors.blue,
      borderRadius: BorderRadius.circular(AppTheme.heroRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: FillOrScroll(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${match.competition.label(l)} · ${match.roundLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.labelLarge?.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CountdownChip(kickoff: match.kickoff),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: match.isHome ? ours : theirs),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                        children: [
                          Text(
                            context.formatTime(match.kickoff),
                            style: context.text.headlineSmall?.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            context.formatShortDate(match.kickoff),
                            style: white70,
                          ),
                          if (match.meetTime != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              l.meetTime(context.formatTime(match.meetTime!)),
                              style: white70,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(child: match.isHome ? theirs : ours),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(
                      Icons.place_outlined,
                      size: 16,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        match.venue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodyMedium?.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                if (footer != null) ...[const SizedBox(height: 12), footer!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamSide extends StatelessWidget {
  const _TeamSide({required this.crest, required this.name});

  final Widget crest;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        crest,
        const SizedBox(height: 6),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.text.labelLarge?.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// "Αύριο", "σε 3 μέρες"… on a white chip.
class CountdownChip extends StatelessWidget {
  const CountdownChip({super.key, required this.kickoff});

  final DateTime kickoff;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final days = DateUtils.dateOnly(kickoff).difference(today).inDays;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.schedule_rounded, size: 14, color: AppColors.red),
          const SizedBox(width: 4),
          Text(
            context.l10n.countdownDays(days < 0 ? 0 : days),
            style: context.text.labelSmall?.copyWith(
              color: AppColors.blueDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Translucent strip used for the footer of [NextMatchCard].
class MatchCardNote extends StatelessWidget {
  const MatchCardNote({
    super.key,
    required this.icon,
    required this.text,
    this.showChevron = false,
  });

  final IconData icon;
  final String text;

  /// A "›" at the end: the card opens more.
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.white),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: context.text.bodyMedium?.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (showChevron)
            const Icon(Icons.chevron_right_rounded, color: AppColors.white),
        ],
      ),
    );
  }
}
