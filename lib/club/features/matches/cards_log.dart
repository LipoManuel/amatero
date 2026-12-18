import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';

/// "Κάρτες ομάδας": player, minute, type, reason, match and note.
class CardsLog extends StatelessWidget {
  const CardsLog({
    super.key,
    required this.cards,
    required this.members,
    required this.matches,
    this.showPlayer = true,
  });

  final List<CardRecord> cards;
  final List<Member> members;
  final List<FootballMatch> matches;

  /// False on the profile, where every card is the user's own.
  final bool showPlayer;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) return EmptyNote(context.l10n.noCards);
    final membersById = {for (final m in members) m.id: m};
    final matchesById = {for (final m in matches) m.id: m};

    return Card(
      child: Column(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const Divider(indent: 16, endIndent: 16),
            CardRecordTile(
              card: cards[i],
              member: membersById[cards[i].memberId],
              match: matchesById[cards[i].matchId],
              showPlayer: showPlayer,
            ),
          ],
        ],
      ),
    );
  }
}

class CardRecordTile extends StatelessWidget {
  const CardRecordTile({
    super.key,
    required this.card,
    required this.member,
    required this.match,
    this.showPlayer = true,
  });

  final CardRecord card;
  final Member? member;
  final FootballMatch? match;
  final bool showPlayer;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final muted = context.text.bodySmall?.copyWith(color: AppColors.muted);
    final heading = showPlayer ? (member?.fullName ?? '—') : card.reason;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: CardIcon(type: card.type, height: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        heading,
                        style: context.text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      l.minuteShort(card.minute),
                      style: context.text.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                if (showPlayer) Text(card.reason),
                if (match != null)
                  Text(
                    '${l.versus(match!.opponent)} · '
                    '${context.formatShortDate(match!.kickoff)}',
                    style: muted,
                  ),
                if (card.note != null && card.note!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      card.note!,
                      style: muted?.copyWith(fontStyle: FontStyle.italic),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
