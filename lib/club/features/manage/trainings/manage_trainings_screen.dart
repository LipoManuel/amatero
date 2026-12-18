import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/widgets/common.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';
import 'presence_screen.dart';
import 'training_form_screen.dart';

/// Coach/admin: every session, upcoming first, with edit, presence,
/// cancel and delete.
class ManageTrainingsScreen extends ConsumerWidget {
  const ManageTrainingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return ManageListScaffold(
      title: l.navTraining,
      addLabel: l.trainingNew,
      onAdd: () => pushForm<void>(context, const TrainingFormScreen()),
      body: AsyncValueView(
        value: ref.watch(sessionsProvider),
        builder: (sessions) {
          final now = DateTime.now();
          final upcoming = upcomingSessionsOf(
            sessions,
            now,
            includeCancelled: true,
          );
          final past = pastSessionsOf(sessions, now, includeCancelled: true);
          if (sessions.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [EmptyNote(l.noUpcomingSessions)],
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            children: [
              SectionHeader(title: l.upcomingSessions),
              if (upcoming.isEmpty) EmptyNote(l.noUpcomingSessions),
              for (final s in upcoming) _SessionRow(session: s),
              SectionHeader(title: l.pastSessions),
              if (past.isEmpty) EmptyNote(l.noPastSessions),
              for (final s in past.take(20)) _SessionRow(session: s),
            ],
          );
        },
      ),
    );
  }
}

class _SessionRow extends ConsumerWidget {
  const _SessionRow({required this.session});

  final TrainingSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final actions = ref.read(manageActionsProvider);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: () =>
              pushForm<void>(context, TrainingFormScreen(session: session)),
          title: Text(
            context.formatLongDate(session.start),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              decoration: session.cancelled ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${l.timeRange(context.formatTime(session.start), context.formatTime(session.end))}'
                '${session.focus.isEmpty ? '' : ' · ${session.focus}'}',
              ),
              if (session.cancelled)
                Pill(label: l.cancelled, color: AppColors.danger),
            ],
          ),
          trailing: PopupMenuButton<VoidCallback>(
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: () => pushForm<void>(
                  context,
                  TrainingFormScreen(session: session),
                ),
                child: Text(l.edit),
              ),
              PopupMenuItem(
                value: () =>
                    pushForm<void>(context, PresenceScreen(session: session)),
                child: Text(l.markPresence),
              ),
              PopupMenuItem(
                value: () => runGuarded(
                  context,
                  () => actions.setSessionCancelled(
                    session.id,
                    cancelled: !session.cancelled,
                  ),
                  success: l.saved,
                ),
                child: Text(
                  session.cancelled ? l.restoreSession : l.cancelSession,
                ),
              ),
              PopupMenuItem(
                value: () async {
                  final ok = await confirmDelete(
                    context,
                    name: context.formatLongDate(session.start),
                  );
                  if (ok && context.mounted) {
                    await runGuarded(
                      context,
                      () => actions.deleteSession(session.id),
                      success: l.deleted,
                    );
                  }
                },
                child: Text(
                  l.delete,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
