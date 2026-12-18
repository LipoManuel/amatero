import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/attendance.dart';
import '../../shared/widgets/common.dart';
import '../manage/manage_ui.dart';
import '../../shared/calendar_export.dart';
import 'planning_providers.dart';
import 'session_actions.dart';
import '../../shared/widgets/rsvp_choice.dart';

class MyAttendanceCard extends StatelessWidget {
  const MyAttendanceCard({
    super.key,
    required this.attended,
    required this.total,
  });

  final int attended;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : attended / total;
    return PaddedCard(
      child: Row(
        children: [
          SizedBox.square(
            dimension: 56,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: ratio,
                  strokeWidth: 6,
                  color: AppColors.success,
                  backgroundColor: AppColors.border,
                ),
                Center(
                  child: Text(
                    '${(ratio * 100).round()}%',
                    style: context.text.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.myAttendance,
                  style: context.text.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.attendedOf(attended, total),
                  style: context.text.bodyMedium?.copyWith(
                    color: AppColors.muted,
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

/// One upcoming session with its own RSVP.
class SessionCard extends ConsumerWidget {
  const SessionCard({
    super.key,
    required this.session,
    required this.user,
    required this.members,
    required this.attendance,
  });

  final TrainingSession session;
  final Member user;
  final List<Member> members;
  final List<Attendance> attendance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final summary =
        ref.watch(attendanceCountsProvider).value?[session.id] ??
        AttendanceSummary.empty;
    final canSeeList = user.can(AppAction.viewAllAttendance);
    final canRemind = user.can(AppAction.sendReminders);
    final canEdit = user.can(AppAction.manageTrainings);

    return PaddedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _DateBlock(date: session.start),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.focus.isEmpty ? l.legendTraining : session.focus,
                      style: context.text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        decoration: session.cancelled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${l.timeRange(context.formatTime(session.start), context.formatTime(session.end))}'
                      ' · ${session.place}',
                      style: context.text.bodySmall?.copyWith(
                        color: AppColors.muted,
                        decoration: session.cancelled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (session.moved && session.originalStart != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Pill(
                          label: movedLabel(context, session),
                          color: AppColors.blue,
                        ),
                      ),
                    if (session.cancelled)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Pill(
                          label: (session.cancelReason ?? '').isEmpty
                              ? l.cancelled
                              : l.cancelledWithReason(session.cancelReason!),
                          color: AppColors.danger,
                        ),
                      ),
                  ],
                ),
              ),
              if (!session.cancelled && session.end.isAfter(DateTime.now()))
                IconButton(
                  tooltip: l.addToCalendar,
                  icon: const Icon(Icons.event_available_outlined),
                  onPressed: () => exportToCalendar(context, [
                    session,
                  ], fileName: 'asteras-proponisi.ics'),
                ),
              if (canEdit) SessionCoachMenu(session: session),
            ],
          ),
          // Totals only for admin, coach and captain (0013).
          if (!session.cancelled && canSeeList) ...[
            const SizedBox(height: 12),
            AttendanceBar(summary: summary),
          ],
          if (!session.cancelled &&
              countsInAttendance(user) &&
              user.can(AppAction.rsvp)) ...[
            const SizedBox(height: 12),
            RsvpChoice(session: session, memberId: user.id),
          ],
          if (!session.cancelled && (canSeeList || canRemind))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 4,
                children: [
                  if (canSeeList)
                    TextButton.icon(
                      onPressed: () => _showAttendanceList(context),
                      icon: const Icon(Icons.list_alt_rounded, size: 18),
                      label: Text(l.whoIsComing),
                    ),
                  if (canRemind)
                    TextButton.icon(
                      onPressed: () => runGuarded(
                        context,
                        () => ref
                            .read(planningActionsProvider)
                            .sendReminder(
                              l.reminderTitle,
                              l.reminderBody(
                                '${context.formatLongDate(session.start)} '
                                '${context.formatTime(session.start)}',
                              ),
                            ),
                        success: l.reminderPosted,
                      ),
                      icon: const Icon(
                        Icons.notifications_active_outlined,
                        size: 18,
                      ),
                      label: Text(l.sendReminder),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showAttendanceList(BuildContext context) {
    final counted = members.where(countsInAttendance).toList()
      ..sort((a, b) => a.shirtNumber!.compareTo(b.shirtNumber!));
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (context, controller) => ListView(
          controller: controller,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                context.l10n.whoIsComing,
                style: context.text.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final m in counted)
              ListTile(
                leading: NumberAvatar(number: m.shirtNumber!, size: 34),
                title: Text(m.fullName),
                trailing: _ResponseIcon(
                  response: responseOf(session.id, m.id, attendance),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ResponseIcon extends StatelessWidget {
  const _ResponseIcon({required this.response});

  final RsvpResponse response;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return switch (response) {
      RsvpResponse.yes => Tooltip(
        message: l.rsvpYes,
        child: const Icon(Icons.check_circle, color: AppColors.success),
      ),
      RsvpResponse.no => Tooltip(
        message: l.rsvpNo,
        child: const Icon(Icons.cancel, color: AppColors.danger),
      ),
      RsvpResponse.late => Tooltip(
        message: l.rsvpLate,
        child: const Icon(Icons.schedule_rounded, color: AppColors.blue),
      ),
      RsvpResponse.none => const Icon(
        Icons.help_outline_rounded,
        color: AppColors.neutral,
      ),
    };
  }
}

class _DateBlock extends StatelessWidget {
  const _DateBlock({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.blue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            context.formatWeekdayShort(date),
            style: context.text.labelSmall?.copyWith(
              color: AppColors.blue,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '${date.day}',
            style: context.text.titleLarge?.copyWith(
              color: AppColors.blue,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class PastSessionTile extends StatelessWidget {
  const PastSessionTile({super.key, required this.session, this.trailing});

  final TrainingSession session;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(
        context.formatLongDate(session.start),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(session.focus),
      trailing: trailing,
    );
  }
}
