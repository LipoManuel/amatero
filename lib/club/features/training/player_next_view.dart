import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/calendar_export.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/attendance.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/rsvp_choice.dart';
import '../auth/auth_controller.dart';
import '../manage/manage_ui.dart';
import 'attendance_names.dart';
import 'exercise_widgets.dart';
import 'planning_providers.dart';
import 'session_actions.dart';

/// "Επόμενη" for players, captains and staff: the next session, my answer,
/// team counts (no names), "Τι να φέρω" and the published plan. Captains also
/// see the names and can send a reminder.
class PlayerNextView extends ConsumerWidget {
  const PlayerNextView({super.key, required this.session});

  final TrainingSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final summary =
        ref.watch(attendanceCountsProvider).value?[session.id] ??
        AttendanceSummary.empty;
    final isCaptainView = user.can(AppAction.viewAllAttendance);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _HeroCard(session: session),
        if (countsInAttendance(user)) ...[
          SectionHeader(title: l.myAnswer),
          PaddedCard(
            child: RsvpChoice(session: session, memberId: user.id),
          ),
        ],
        const SizedBox(height: 12),
        // Players see only their own answer; totals and names are for the
        // captain, coach and admin (0013).
        PaddedCard(
          child: isCaptainView
              ? AttendanceBar(summary: summary)
              : const AttendancePrivateNote(),
        ),
        if (isCaptainView) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              key: const Key('captainReminder'),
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
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(l.sendReminder),
            ),
          ),
          AttendanceNameLists(session: session),
        ],
        if ((session.bringNotes ?? '').trim().isNotEmpty) ...[
          SectionHeader(title: l.whatToBring),
          PaddedCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.backpack_outlined, color: AppColors.blue),
                const SizedBox(width: 10),
                Expanded(child: Text(session.bringNotes!)),
              ],
            ),
          ),
        ],
        SectionHeader(title: l.sessionPlan),
        if (!session.planPublished)
          EmptyNote(l.planComing)
        else
          _PlanTimeline(session: session),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.session});

  final TrainingSession session;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final now = DateTime.now();
    final until = session.start.difference(now);
    final today = DateUtils.dateOnly(now);
    final days = DateUtils.dateOnly(session.start).difference(today).inDays;
    final countdown = days == 0 && until.inHours >= 1
        ? l.countdownHours(until.inHours)
        : l.countdownDays(days < 0 ? 0 : days);
    final white70 = context.text.bodyMedium?.copyWith(color: Colors.white70);

    return Container(
      key: const Key('nextSessionHero'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.blueDark, AppColors.blue],
        ),
        borderRadius: BorderRadius.circular(AppTheme.heroRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.nextTraining,
                  style: context.text.labelLarge?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  countdown,
                  style: context.text.labelSmall?.copyWith(
                    color: AppColors.blueDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            context.formatLongDate(session.start),
            style: context.text.headlineSmall?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${l.timeRange(context.formatTime(session.start), context.formatTime(session.end))}'
            ' · ${session.place}',
            style: white70,
          ),
          if (session.focus.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(session.focus, style: white70),
          ],
          if (session.moved && session.originalStart != null) ...[
            const SizedBox(height: 6),
            Text(movedLabel(context, session), style: white70),
          ],
          if ((session.coachNote ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${l.coachNote}: ${session.coachNote}',
                style: context.text.bodyMedium?.copyWith(
                  color: AppColors.white,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: AppColors.white),
            onPressed: () => exportToCalendar(context, [
              session,
            ], fileName: 'asteras-proponisi.ics'),
            icon: const Icon(Icons.event_available_outlined, size: 18),
            label: Text(l.addToCalendar),
          ),
        ],
      ),
    );
  }
}

/// The published plan as a timeline: start time of each block, then the
/// exercise card (tap for details).
class _PlanTimeline extends ConsumerWidget {
  const _PlanTimeline({required this.session});

  final TrainingSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final exercises = {
      for (final e in ref.watch(exercisesProvider).value ?? const <Exercise>[])
        e.id: e,
    };
    return AsyncValueView(
      value: ref.watch(sessionPlanProvider(session.id)),
      builder: (plan) {
        if (plan.isEmpty) return EmptyNote(l.planEmpty);
        var at = session.start;
        final rows = <Widget>[];
        for (final item in plan) {
          final e = exercises[item.exerciseId];
          if (e == null) continue;
          final minutes = item.durationMin ?? e.durationMin;
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 52,
                    child: Column(
                      children: [
                        Text(
                          context.formatTime(at),
                          style: context.text.labelMedium?.copyWith(
                            color: AppColors.blue,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Container(width: 2, color: AppColors.border),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ExerciseCard(
                        exercise: e,
                        minutes: minutes,
                        notes: item.notes,
                        showWhy: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
          at = at.add(Duration(minutes: minutes));
        }
        return Column(children: rows);
      },
    );
  }
}
