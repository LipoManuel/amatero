import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../features/manage/manage_ui.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/attendance.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/rsvp_choice.dart';
import '../training/attendance_names.dart';

/// "Συμμετοχή στον αγώνα" under the next match.
///
/// Players answer "Θα έρθω / Δεν μπορώ" until [ClubSettings.matchRsvpLockHours]
/// before kickoff (the database enforces it too). Who answered what, and the
/// totals, are shown only to admin (management), coach and captain; the
/// database hides other players' answers from everyone else (0013).
class MatchRsvpCard extends ConsumerWidget {
  const MatchRsvpCard({super.key, required this.match, required this.user});

  final FootballMatch match;
  final Member user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final rows =
        ref.watch(matchAttendanceProvider).value ?? const <MatchAttendance>[];
    final settings =
        ref.watch(clubSettingsProvider).value ?? const ClubSettings();
    final canAnswer = countsInAttendance(user) && user.can(AppAction.rsvp);
    final canSeeAll = ref.watch(canViewAllAttendanceProvider);
    final response = matchResponseOf(match.id, user.id, rows);
    final locked = settings.isMatchLocked(match.kickoff);
    final deadline = match.kickoff.subtract(
      Duration(hours: settings.matchRsvpLockHours),
    );

    // Staff neither answer nor see the answers.
    if (!canAnswer && !canSeeAll) return const SizedBox.shrink();

    void answer(RsvpResponse value) => runGuarded(
      context,
      () => ref
          .read(matchAttendanceProvider.notifier)
          .respond(matchId: match.id, memberId: user.id, response: value),
    );

    return Column(
      key: const Key('matchRsvpCard'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.matchAttendance),
        PaddedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (canAnswer) ...[
                if (locked) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AnswerBadge(response: response),
                  ),
                  const SizedBox(height: 6),
                  _Note(
                    key: const Key('matchRsvpLockedNote'),
                    icon: Icons.lock_clock_outlined,
                    text: l.matchRsvpLocked(settings.matchRsvpLockHours),
                  ),
                ] else ...[
                  RsvpButtons(
                    keyPrefix: 'matchRsvp',
                    response: response,
                    onChanged: answer,
                  ),
                  const SizedBox(height: 8),
                  _Note(
                    icon: Icons.schedule_rounded,
                    text: l.matchRsvpDeadline(
                      '${context.formatShortDate(deadline)} '
                      '${context.formatTime(deadline)}',
                    ),
                  ),
                ],
              ],
              if (canSeeAll) ...[
                if (canAnswer) const SizedBox(height: 14),
                AttendanceBar(
                  summary: summarizeMatch(
                    match.id,
                    _players(ref).map((m) => m.id),
                    rows,
                  ),
                ),
              ] else ...[
                const SizedBox(height: 10),
                const AttendancePrivateNote(),
              ],
            ],
          ),
        ),
        if (canSeeAll)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: const Key('matchNamesToggle'),
              tilePadding: const EdgeInsets.symmetric(horizontal: 4),
              childrenPadding: EdgeInsets.zero,
              title: Text(l.attendanceNames),
              children: [_NameLists(match: match, rows: rows)],
            ),
          ),
      ],
    );
  }
}

List<Member> _players(WidgetRef ref) =>
    (ref.watch(membersProvider).value ?? const <Member>[])
        .where((m) => m.active && countsInAttendance(m))
        .toList()
      ..sort((a, b) => (a.shirtNumber ?? 0).compareTo(b.shirtNumber ?? 0));

class _NameLists extends ConsumerWidget {
  const _NameLists({required this.match, required this.rows});

  final FootballMatch match;
  final List<MatchAttendance> rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final players = _players(ref);
    RsvpResponse of(Member m) => matchResponseOf(match.id, m.id, rows);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AttendanceGroup(
          key: const Key('matchListComing'),
          title: l.comingList,
          members: players.where((m) => of(m).isComing).toList(),
          color: AppColors.success,
        ),
        AttendanceGroup(
          key: const Key('matchListNotComing'),
          title: l.notComingList,
          members: players.where((m) => of(m) == RsvpResponse.no).toList(),
          color: AppColors.danger,
        ),
        AttendanceGroup(
          key: const Key('matchListNoReply'),
          title: l.noReplyList,
          members: players.where((m) => of(m) == RsvpResponse.none).toList(),
          color: AppColors.muted,
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.muted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: context.text.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}
