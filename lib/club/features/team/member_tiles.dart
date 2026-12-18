import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';

class StaffTile extends StatelessWidget {
  const StaffTile({super.key, required this.member});

  final Member member;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final phone = member.phone;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: InitialsAvatar(initials: member.initials),
      title: Text(
        member.fullName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(member.title),
            Pill(
              label: member.permissionLevel.label(l),
              color: member.permissionLevel.color,
            ),
          ],
        ),
      ),
      trailing: phone == null
          ? null
          : IconButton(
              tooltip: l.callMember,
              color: AppColors.blue,
              icon: const Icon(Icons.call_outlined),
              // Real dialing comes with url_launcher in a later step.
              onPressed: () => context.showSnack(l.callingNumber(phone)),
            ),
    );
  }
}

class PlayerTile extends StatelessWidget {
  const PlayerTile({super.key, required this.member, required this.cards});

  final Member member;
  final ({int yellow, int red}) cards;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tags = member.tags.toList()
      ..sort((a, b) => a.index.compareTo(b.index));

    return ListTile(
      key: Key('playerTile-${member.id}'),
      onTap: () => context.push(AppRoutes.player(member.id)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: NumberAvatar(number: member.shirtNumber!),
      title: Text(
        member.fullName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              [
                if (member.position != null) member.position!.label(l),
                l.playerStatsLine(member.matchesPlayed, member.goals),
              ].join(' · '),
            ),
            for (final tag in tags) Pill(label: tag.label(l), color: tag.color),
          ],
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CardCount(type: CardType.yellow, count: cards.yellow),
          const SizedBox(width: 10),
          _CardCount(type: CardType.red, count: cards.red),
        ],
      ),
    );
  }
}

class _CardCount extends StatelessWidget {
  const _CardCount({required this.type, required this.count});

  final CardType type;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${type.label(context.l10n)}: $count',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CardIcon(type: type, height: 14),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: context.text.labelLarge?.copyWith(
              color: count == 0 ? AppColors.neutral : AppColors.text,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
