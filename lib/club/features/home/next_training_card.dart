import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/attendance.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/rsvp_choice.dart';

/// White card with the next session, its attendance and the RSVP toggle.
class NextTrainingCard extends ConsumerWidget {
  const NextTrainingCard({
    super.key,
    required this.session,
    required this.user,
  });

  final TrainingSession session;
  final Member user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final summary =
        ref.watch(attendanceCountsProvider).value?[session.id] ??
        AttendanceSummary.empty;
    final canRsvp = countsInAttendance(user) && user.can(AppAction.rsvp);
    // Totals only for admin, coach and captain (0013).
    final canSeeAll = user.can(AppAction.viewAllAttendance);

    return Card(
      child: FillOrScroll(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.directions_run_rounded,
                        color: AppColors.blue,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l.nextTraining,
                        style: context.text.labelLarge?.copyWith(
                          color: AppColors.blue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.formatLongDate(session.start),
                    style: context.text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _InfoLine(
                    icon: Icons.schedule_rounded,
                    text: l.timeRange(
                      context.formatTime(session.start),
                      context.formatTime(session.end),
                    ),
                  ),
                  _InfoLine(icon: Icons.place_outlined, text: session.place),
                  _InfoLine(icon: Icons.flag_outlined, text: session.focus),
                ],
              ),
              if (session.coachNote != null) ...[
                const SizedBox(height: 12),
                _CoachNote(note: session.coachNote!),
              ],
              const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (canSeeAll) AttendanceBar(summary: summary),
                  if (canRsvp) ...[
                    if (canSeeAll) const SizedBox(height: 12),
                    RsvpChoice(session: session, memberId: user.id),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: context.text.bodyMedium?.copyWith(color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoachNote extends StatelessWidget {
  const _CoachNote({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.blue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.coachNote,
            style: context.text.labelMedium?.copyWith(
              color: AppColors.blue,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(note, style: context.text.bodyMedium),
        ],
      ),
    );
  }
}
