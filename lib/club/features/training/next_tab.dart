import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/attendance.dart';
import '../../shared/widgets/common.dart';
import '../auth/auth_controller.dart';
import '../manage/manage_ui.dart';
import 'exercise_widgets.dart';
import 'player_next_view.dart';
import 'planning_providers.dart';
import 'session_actions.dart';
import '../../shared/widgets/rsvp_choice.dart';

/// "Επόμενη": the next session with live RSVP counts and its plan. Coaches
/// build the plan; players see it once published.
class NextTab extends ConsumerWidget {
  const NextTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    return AsyncValueView(
      value: ref.watch(sessionsProvider),
      builder: (sessions) {
        final upcoming = upcomingSessionsOf(sessions, DateTime.now());
        if (upcoming.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [EmptyNote(l.noNextSession)],
          );
        }
        final session = upcoming.first;
        final canManage = user.can(AppAction.manageTrainings);
        if (!canManage) return PlayerNextView(session: session);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _NextSessionHeader(session: session, user: user),
            SectionHeader(
              title: l.sessionPlan,
              trailing: canManage
                  ? Pill(
                      label: session.planPublished
                          ? l.planPublishedBadge
                          : l.planDraftBadge,
                      color: session.planPublished
                          ? AppColors.success
                          : AppColors.muted,
                    )
                  : null,
            ),
            if (canManage)
              PlanEditor(session: session, allSessions: sessions)
            else if (!session.planPublished)
              EmptyNote(l.planNotPublished)
            else
              _PlanView(session: session),
          ],
        );
      },
    );
  }
}

class _NextSessionHeader extends ConsumerWidget {
  const _NextSessionHeader({required this.session, required this.user});

  final TrainingSession session;
  final Member user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final summary =
        ref.watch(attendanceCountsProvider).value?[session.id] ??
        AttendanceSummary.empty;
    return PaddedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.formatLongDate(session.start),
                  style: context.text.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (user.can(AppAction.manageTrainings))
                SessionCoachMenu(session: session),
            ],
          ),
          Text(
            '${l.timeRange(context.formatTime(session.start), context.formatTime(session.end))}'
            ' · ${session.place}',
            style: context.text.bodyMedium?.copyWith(color: AppColors.muted),
          ),
          if (session.moved && session.originalStart != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Pill(
                  label: movedLabel(context, session),
                  color: AppColors.blue,
                ),
              ),
            ),
          if (session.focus.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(session.focus, style: context.text.titleSmall),
          ],
          if ((session.coachNote ?? '').isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.blue.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('${l.coachNote}: ${session.coachNote}'),
            ),
          ],
          const SizedBox(height: 12),
          AttendanceBar(summary: summary),
          if (countsInAttendance(user)) ...[
            const SizedBox(height: 12),
            RsvpChoice(session: session, memberId: user.id),
          ],
        ],
      ),
    );
  }
}

/// Players' read-only view of a published plan.
class _PlanView extends ConsumerWidget {
  const _PlanView({required this.session});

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
        return Column(
          children: [
            for (final item in plan)
              if (exercises[item.exerciseId] != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ExerciseCard(
                    exercise: exercises[item.exerciseId]!,
                    minutes: item.durationMin,
                    notes: item.notes,
                    showWhy: true,
                  ),
                ),
          ],
        );
      },
    );
  }
}

/// Coach/admin plan builder: add, reorder, durations, notes, copy from a
/// previous session, publish, and fit the exercises to the expected turnout.
class PlanEditor extends ConsumerStatefulWidget {
  const PlanEditor({
    super.key,
    required this.session,
    required this.allSessions,
  });

  final TrainingSession session;
  final List<TrainingSession> allSessions;

  @override
  ConsumerState<PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState extends ConsumerState<PlanEditor> {
  List<SessionExercise>? _items;

  Future<void> _save(List<SessionExercise> items) async {
    setState(() => _items = items);
    await runGuarded(
      context,
      () => ref
          .read(planningActionsProvider)
          .saveSessionPlan(widget.session.id, items),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final plan = ref.watch(sessionPlanProvider(widget.session.id));
    final library = ref.watch(exercisesProvider).value ?? const <Exercise>[];
    final byId = {for (final e in library) e.id: e};
    final expected =
        (ref.watch(attendanceCountsProvider).value?[widget.session.id] ??
                AttendanceSummary.empty)
            .yes;

    return AsyncValueView(
      value: plan,
      builder: (loaded) {
        final items = _items ?? loaded;
        final planned = items.fold<int>(
          0,
          (sum, i) =>
              sum + (i.durationMin ?? byId[i.exerciseId]?.durationMin ?? 0),
        );
        final length = widget.session.length.inMinutes;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l.planTotal(planned, length),
                  style: context.text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: planned > length ? AppColors.danger : AppColors.text,
                  ),
                ),
                Pill(
                  label: l.expectedPlayers(expected),
                  color: AppColors.success,
                ),
              ],
            ),
            if (planned > length)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  l.planTooLong,
                  style: context.text.bodySmall?.copyWith(
                    color: AppColors.danger,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            if (items.isEmpty) EmptyNote(l.planEmpty),
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorder: (from, to) {
                final list = [...items];
                final moved = list.removeAt(from);
                list.insert(to > from ? to - 1 : to, moved);
                _save(list);
              },
              children: [
                for (var i = 0; i < items.length; i++)
                  _PlanItemTile(
                    key: ValueKey('plan-${items[i].id}-$i'),
                    index: i,
                    item: items[i],
                    exercise: byId[items[i].exerciseId],
                    library: library,
                    expected: expected,
                    onChanged: (updated) => _save([...items]..[i] = updated),
                    onReplace: (exercise) => _save(
                      [...items]
                        ..[i] = SessionExercise(
                          id: items[i].id,
                          sessionId: items[i].sessionId,
                          exerciseId: exercise.id,
                          sortOrder: items[i].sortOrder,
                          notes: items[i].notes,
                        ),
                    ),
                    onRemove: () => _save([...items]..removeAt(i)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  key: const Key('addExerciseToPlan'),
                  onPressed: () async {
                    final picked = await pickExercise(
                      context,
                      library.where((e) => !e.archived).toList(),
                    );
                    if (picked == null) return;
                    await _save([
                      ...items,
                      SessionExercise(
                        id: 'new-${DateTime.now().microsecondsSinceEpoch}',
                        sessionId: widget.session.id,
                        exerciseId: picked.id,
                        sortOrder: items.length + 1,
                      ),
                    ]);
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l.addExercise),
                ),
                OutlinedButton.icon(
                  onPressed: () => _copyFromPrevious(context),
                  icon: const Icon(Icons.copy_all_rounded),
                  label: Text(l.copyPlan),
                ),
                FilledButton.icon(
                  key: const Key('publishPlan'),
                  onPressed: () => runGuarded(
                    context,
                    () => ref
                        .read(planningActionsProvider)
                        .setPlanPublished(
                          widget.session.id,
                          published: !widget.session.planPublished,
                        ),
                    success: l.saved,
                  ),
                  icon: Icon(
                    widget.session.planPublished
                        ? Icons.visibility_off_outlined
                        : Icons.campaign_outlined,
                  ),
                  label: Text(
                    widget.session.planPublished
                        ? l.squadUnpublish
                        : l.publishPlan,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _copyFromPrevious(BuildContext context) async {
    final l = context.l10n;
    final repo = ref.read(planningRepositoryProvider);
    final previous =
        widget.allSessions
            .where(
              (s) =>
                  s.start.isBefore(widget.session.start) &&
                  s.id != widget.session.id,
            )
            .toList()
          ..sort((a, b) => b.start.compareTo(a.start));
    for (final s in previous.take(30)) {
      final plan = await repo.fetchSessionPlan(s.id);
      if (plan.isEmpty) continue;
      if (!context.mounted) return;
      final ok = await confirmAction(
        context,
        title: l.copyPlan,
        body: '${context.formatLongDate(s.start)} · ${plan.length}',
        confirmLabel: l.copy,
      );
      if (!ok) return;
      await _save([
        for (final p in plan)
          SessionExercise(
            id: 'copy-${p.id}',
            sessionId: widget.session.id,
            exerciseId: p.exerciseId,
            sortOrder: p.sortOrder,
            durationMin: p.durationMin,
            notes: p.notes,
          ),
      ]);
      return;
    }
    if (context.mounted) context.showSnack(l.noPreviousPlans);
  }
}

class _PlanItemTile extends StatelessWidget {
  const _PlanItemTile({
    super.key,
    required this.index,
    required this.item,
    required this.exercise,
    required this.library,
    required this.expected,
    required this.onChanged,
    required this.onReplace,
    required this.onRemove,
  });

  final int index;
  final SessionExercise item;
  final Exercise? exercise;
  final List<Exercise> library;
  final int expected;
  final ValueChanged<SessionExercise> onChanged;
  final ValueChanged<Exercise> onReplace;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final e = exercise;
    final minutes = item.durationMin ?? e?.durationMin ?? 0;
    final fits = e == null || expected == 0 || e.fits(expected);
    final alternatives = e == null || fits
        ? const <Exercise>[]
        : library
              .where(
                (x) =>
                    !x.archived &&
                    x.id != e.id &&
                    x.category == e.category &&
                    x.fits(expected),
              )
              .take(3)
              .toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e?.name ?? '—',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (e != null)
                          Text(
                            e.category.label(l),
                            style: context.text.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  ActionChip(
                    label: Text(l.minutesShort(minutes)),
                    onPressed: () async {
                      final value = await _askNumber(
                        context,
                        l.durationOverride,
                        minutes,
                      );
                      if (value != null) {
                        onChanged(item.copyWith(durationMin: value));
                      }
                    },
                  ),
                  IconButton(
                    tooltip: l.planNotes,
                    icon: Icon(
                      (item.notes ?? '').isEmpty
                          ? Icons.note_add_outlined
                          : Icons.sticky_note_2_outlined,
                    ),
                    onPressed: () async {
                      final text = await _askText(
                        context,
                        l.planNotes,
                        item.notes ?? '',
                      );
                      if (text != null) onChanged(item.copyWith(notes: text));
                    },
                  ),
                  IconButton(
                    tooltip: l.delete,
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.danger,
                    ),
                    onPressed: onRemove,
                  ),
                ],
              ),
              if ((item.notes ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(44, 0, 8, 4),
                  child: Text(item.notes!, style: context.text.bodySmall),
                ),
              if (!fits)
                Padding(
                  padding: const EdgeInsets.fromLTRB(44, 4, 8, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: AppColors.danger,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              expected < e.minPlayers
                                  ? l.needsPlayers(e.minPlayers, expected)
                                  : l.tooManyPlayers(e.maxPlayers!, expected),
                              style: context.text.bodySmall?.copyWith(
                                color: AppColors.danger,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (alternatives.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(l.alternatives, style: context.text.bodySmall),
                            for (final alt in alternatives)
                              ActionChip(
                                avatar: const Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 16,
                                ),
                                label: Text(alt.name),
                                onPressed: () => onReplace(alt),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<int?> _askNumber(
    BuildContext context,
    String label,
    int initial,
  ) async {
    final controller = TextEditingController(text: '$initial');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(label),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.save),
          ),
        ],
      ),
    );
    final value = int.tryParse(controller.text);
    controller.dispose();
    if (ok != true || value == null || value < 1 || value > 180) return null;
    return value;
  }

  Future<String?> _askText(
    BuildContext context,
    String label,
    String initial,
  ) async {
    final controller = TextEditingController(text: initial);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(label),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 4,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.save),
          ),
        ],
      ),
    );
    final text = controller.text.trim();
    controller.dispose();
    return ok == true ? text : null;
  }
}
