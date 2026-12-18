import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../manage/manage_ui.dart';
import '../manage/trainings/presence_screen.dart';
import '../manage/trainings/training_form_screen.dart';
import 'planning_providers.dart';

/// "Μεταφέρθηκε από Τρ 12/12 19:30".
String movedLabel(BuildContext context, TrainingSession session) =>
    context.l10n.movedFrom(
      '${context.formatWeekdayShort(session.originalStart!)} '
      '${context.formatNumericDate(session.originalStart!)} '
      '${context.formatTime(session.originalStart!)}',
    );

/// Coach/admin menu on a session: edit, move, cancel/restore, attendance,
/// delete. Moving and cancelling notify the players automatically.
class SessionCoachMenu extends ConsumerWidget {
  const SessionCoachMenu({super.key, required this.session});

  final TrainingSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final actions = ref.read(planningActionsProvider);

    Future<void> move() async {
      final date = await pickDate(context, session.start);
      if (date == null || !context.mounted) return;
      final time = await pickTime(
        context,
        TimeOfDay.fromDateTime(session.start),
      );
      if (time == null || !context.mounted) return;
      final start = atTime(date, time);
      final end = start.add(session.length);
      await runGuarded(
        context,
        () => actions.moveSession(session.id, start, end),
        success: l.playersNotified,
      );
    }

    Future<void> cancel() async {
      final reason = await _askReason(context);
      if (reason == null || !context.mounted) return;
      await runGuarded(
        context,
        () =>
            actions.cancelSession(session.id, cancelled: true, reason: reason),
        success: l.playersNotified,
      );
    }

    Future<void> delete() async {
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
    }

    return PopupMenuButton<VoidCallback>(
      key: Key('sessionMenu-${session.id}'),
      tooltip: l.manage,
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () =>
              pushForm<void>(context, TrainingFormScreen(session: session)),
          child: Text(l.edit),
        ),
        if (!session.cancelled)
          PopupMenuItem(value: move, child: Text(l.moveSession)),
        PopupMenuItem(
          value: () =>
              pushForm<void>(context, PresenceScreen(session: session)),
          child: Text(l.markPresence),
        ),
        if (session.cancelled)
          PopupMenuItem(
            value: () => runGuarded(
              context,
              () => actions.cancelSession(session.id, cancelled: false),
              success: l.playersNotified,
            ),
            child: Text(l.restoreSession),
          )
        else
          PopupMenuItem(value: cancel, child: Text(l.cancelSession)),
        PopupMenuItem(
          value: delete,
          child: Text(
            l.delete,
            style: const TextStyle(color: AppColors.danger),
          ),
        ),
      ],
    );
  }

  Future<String?> _askReason(BuildContext context) async {
    final l = context.l10n;
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.cancelReasonTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: l.cancelReasonField),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.cancelSession),
          ),
        ],
      ),
    );
    final text = controller.text.trim();
    controller.dispose();
    return ok == true ? text : null;
  }
}
