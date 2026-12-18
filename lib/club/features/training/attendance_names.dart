import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/rsvp_choice.dart';
import '../auth/auth_controller.dart';

/// Έρχονται / Δεν έρχονται / Χωρίς απάντηση with names, for captain, coach
/// and admin. Absence reasons only for coach/admin (the database hides them
/// from everyone else anyway).
class AttendanceNameLists extends ConsumerWidget {
  const AttendanceNameLists({super.key, required this.session});

  final TrainingSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(authControllerProvider);
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final attendance =
        ref.watch(attendanceProvider).value ?? const <Attendance>[];
    final showReasons = user != null && user.can(AppAction.manageTrainings);
    final notes = showReasons
        ? (ref.watch(absenceNotesProvider).value ?? const <AbsenceNote>[])
        : const <AbsenceNote>[];

    Attendance? row(Member m) => attendance
        .where((a) => a.sessionId == session.id && a.memberId == m.id)
        .firstOrNull;
    final players = members.where(countsInAttendance).toList()
      ..sort((a, b) => (a.shirtNumber ?? 0).compareTo(b.shirtNumber ?? 0));
    final coming = players
        .where((m) => row(m)?.response.isComing ?? false)
        .toList();
    final notComing = players
        .where((m) => row(m)?.response == RsvpResponse.no)
        .toList();
    final noReply = players
        .where(
          (m) => (row(m)?.response ?? RsvpResponse.none) == RsvpResponse.none,
        )
        .toList();

    String? subtitle(Member m) {
      final a = row(m);
      if (a?.response == RsvpResponse.late) {
        return a!.lateEta == null ? l.answerLate : l.lateEtaShort(a.lateEta!);
      }
      if (a?.response == RsvpResponse.no) {
        final n = notes
            .where((n) => n.sessionId == session.id && n.memberId == m.id)
            .firstOrNull;
        if (n == null) return null;
        return [
          n.reason.label(context),
          if ((n.comment ?? '').isNotEmpty) n.comment!,
        ].join(' · ');
      }
      return null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AttendanceGroup(
          key: const Key('listComing'),
          title: l.comingList,
          members: coming,
          color: AppColors.success,
          subtitle: subtitle,
        ),
        AttendanceGroup(
          key: const Key('listNotComing'),
          title: l.notComingList,
          members: notComing,
          color: AppColors.danger,
          subtitle: subtitle,
        ),
        AttendanceGroup(
          key: const Key('listNoReply'),
          title: l.noReplyList,
          members: noReply,
          color: AppColors.muted,
        ),
      ],
    );
  }
}

/// One card of names ("Έρχονται 12" and the list), for trainings and matches.
class AttendanceGroup extends StatelessWidget {
  const AttendanceGroup({
    super.key,
    required this.title,
    required this.members,
    required this.color,
    this.subtitle,
  });

  final String title;
  final List<Member> members;
  final Color color;
  final String? Function(Member)? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: context.text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Pill(label: '${members.length}', color: color),
                ],
              ),
            ),
            if (members.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text('—'),
              ),
            for (final m in members)
              ListTile(
                dense: true,
                leading: NumberAvatar(number: m.shirtNumber ?? 0, size: 30),
                title: Text(m.fullName),
                subtitle: switch (subtitle?.call(m)) {
                  final String text => Text(text),
                  null => null,
                },
              ),
          ],
        ),
      ),
    );
  }
}
