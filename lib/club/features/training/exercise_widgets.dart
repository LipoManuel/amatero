import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/external_links.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';
import '../../data/data_providers.dart';
import '../auth/auth_controller.dart';
import '../manage/manage_ui.dart';
import 'exercise_form_screen.dart';
import 'planning_providers.dart';

/// Opens the exercise video right away (called directly from the tap, with
/// no await before it, so the browser does not block it as a pop-up).
Future<void> openExerciseVideo(
  BuildContext context,
  WidgetRef ref,
  Exercise exercise,
) async {
  final uri = videoUriOf(exercise.youtubeUrl);
  if (uri == null) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final error = context.l10n.genericError;
  var opened = false;
  try {
    opened = await ref.read(urlOpenerProvider)(uri);
  } catch (_) {}
  if (!opened) {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }
}

/// Whether tapping the picture should open a video.
bool hasVideo(Exercise e) =>
    e.mediaType == ExerciseMedia.youtube && videoUriOf(e.youtubeUrl) != null;

/// The exercise's picture: YouTube thumbnail, uploaded image, or an icon.
class ExerciseThumbnail extends ConsumerWidget {
  const ExerciseThumbnail({
    super.key,
    required this.exercise,
    this.size = 72,
    this.playable = true,
  });

  final Exercise exercise;
  final double size;

  /// Tapping a video thumbnail opens the video (instead of the card's tap).
  final bool playable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String? url;
    if (exercise.mediaType == ExerciseMedia.youtube) {
      url = exercise.youtubeThumbnail;
    } else if (exercise.mediaType == ExerciseMedia.image &&
        exercise.imagePath != null) {
      url = ref.watch(exerciseImageUrlsProvider).value?[exercise.imagePath];
    }
    final fallback = Container(
      color: AppColors.blue.withValues(alpha: 0.08),
      alignment: Alignment.center,
      child: Icon(
        exercise.category.icon,
        color: AppColors.blue,
        size: size * 0.4,
      ),
    );
    final thumbnail = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: size * 16 / 9,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url == null || !url.startsWith('http'))
              fallback
            else
              Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
            if (exercise.mediaType == ExerciseMedia.youtube)
              Center(
                child: Icon(
                  Icons.play_circle_fill_rounded,
                  color: Colors.white,
                  size: size >= 120 ? 56 : 32,
                ),
              ),
          ],
        ),
      ),
    );
    if (!playable || !hasVideo(exercise)) return thumbnail;
    return Semantics(
      button: true,
      label: context.l10n.watchVideo,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: Key('playVideo-${exercise.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => openExerciseVideo(context, ref, exercise),
          child: thumbnail,
        ),
      ),
    );
  }
}

/// A library or plan entry. Tap opens the details.
class ExerciseCard extends StatelessWidget {
  const ExerciseCard({
    super.key,
    required this.exercise,
    this.minutes,
    this.notes,
    this.showWhy = false,
    this.onTap,
  });

  final Exercise exercise;
  final int? minutes;
  final String? notes;
  final bool showWhy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final e = exercise;
    return Card(
      child: InkWell(
        onTap:
            onTap ??
            () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ExerciseDetailScreen(exerciseId: e.id),
              ),
            ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExerciseThumbnail(exercise: e, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Pill(label: e.category.label(l), color: AppColors.blue),
                        Pill(label: l.minutesShort(minutes ?? e.durationMin)),
                        Pill(
                          label: e.intensity.label(l),
                          color: e.intensity.color,
                        ),
                        if (e.archived)
                          Pill(label: l.archived, color: AppColors.danger),
                      ],
                    ),
                    if (showWhy && e.purpose.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${l.fieldPurpose}: ${e.purpose}',
                        style: context.text.bodySmall,
                      ),
                    ],
                    if (showWhy && e.benefits.isNotEmpty)
                      Text(
                        '${l.fieldBenefits}: ${e.benefits}',
                        style: context.text.bodySmall,
                      ),
                    if ((notes ?? '').isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        notes!,
                        style: context.text.bodySmall?.copyWith(
                          color: AppColors.blue,
                          fontStyle: FontStyle.italic,
                        ),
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
}

/// Bottom sheet to choose an exercise for a plan.
Future<Exercise?> pickExercise(BuildContext context, List<Exercise> library) {
  return showModalBottomSheet<Exercise>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ExercisePicker(library: library),
  );
}

class _ExercisePicker extends StatefulWidget {
  const _ExercisePicker({required this.library});

  final List<Exercise> library;

  @override
  State<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<_ExercisePicker> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final list = widget.library
        .where(
          (e) =>
              _query.isEmpty ||
              normalizeForSearch(e.name).contains(normalizeForSearch(_query)),
        )
        .toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: l.exerciseSearch,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(child: Text(l.noExercises))
                : ListView.builder(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: list.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ExerciseCard(
                        exercise: list[i],
                        onTap: () => Navigator.of(context).pop(list[i]),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Full details of an exercise; coaches can edit, archive or delete.
class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(authControllerProvider);
    final exercise = (ref.watch(exercisesProvider).value ?? const <Exercise>[])
        .where((e) => e.id == exerciseId)
        .firstOrNull;
    if (exercise == null || user == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }
    final e = exercise;
    final canManage = user.can(AppAction.manageTrainings);
    final actions = ref.read(planningActionsProvider);

    Widget section(String title, String body) => body.trim().isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.text.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(body),
              ],
            ),
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(e.name),
        actions: [
          if (canManage) ...[
            IconButton(
              tooltip: l.edit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  pushForm<void>(context, ExerciseFormScreen(exercise: e)),
            ),
            PopupMenuButton<VoidCallback>(
              onSelected: (a) => a(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => runGuarded(
                    context,
                    () => actions.setExerciseArchived(
                      e.id,
                      archived: !e.archived,
                    ),
                    success: l.saved,
                  ),
                  child: Text(e.archived ? l.unarchive : l.archive),
                ),
                PopupMenuItem(
                  value: () async {
                    final navigator = Navigator.of(context);
                    final ok = await confirmDelete(context, name: e.name);
                    if (!ok || !context.mounted) return;
                    var archived = false;
                    final done = await runGuarded(
                      context,
                      () async => archived = await actions
                          .deleteOrArchiveExercise(e.id),
                    );
                    if (!done || !context.mounted) return;
                    context.showSnack(
                      archived ? l.exerciseArchivedInstead : l.deleted,
                    );
                    if (!archived) navigator.pop();
                  },
                  child: Text(
                    l.delete,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Center(child: ExerciseThumbnail(exercise: e, size: 160)),
          if (hasVideo(e))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: FilledButton.icon(
                  key: const Key('watchVideo'),
                  onPressed: () => openExerciseVideo(context, ref, e),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(l.watchVideo),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Pill(label: e.category.label(l), color: AppColors.blue),
              Pill(label: l.minutesShort(e.durationMin)),
              Pill(
                label: l.players(e.minPlayers, e.maxPlayers?.toString() ?? '∞'),
                color: AppColors.success,
              ),
              Pill(label: e.intensity.label(l), color: e.intensity.color),
              if (e.archived) Pill(label: l.archived, color: AppColors.danger),
            ],
          ),
          section(l.fieldDescription, e.description),
          section(l.fieldPurpose, e.purpose),
          section(l.fieldBenefits, e.benefits),
          section(l.fieldEquipment, e.equipment ?? ''),
          _UsedInSessions(exerciseId: e.id),
        ],
      ),
    );
  }
}

final _sessionsUsingExerciseProvider =
    FutureProvider.family<List<String>, String>(
      (ref, exerciseId) => ref
          .watch(planningRepositoryProvider)
          .fetchSessionIdsUsingExercise(exerciseId),
    );

/// Upcoming sessions (with a plan the member may see) that include it.
class _UsedInSessions extends ConsumerWidget {
  const _UsedInSessions({required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final ids =
        ref.watch(_sessionsUsingExerciseProvider(exerciseId)).value ??
        const <String>[];
    final sessions = upcomingSessionsOf(
      (ref.watch(sessionsProvider).value ?? const <TrainingSession>[]).where(
        (s) => ids.contains(s.id),
      ),
      DateTime.now(),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.usedInSessions,
            style: context.text.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          if (sessions.isEmpty)
            Text(
              l.notInUpcoming,
              style: context.text.bodySmall?.copyWith(color: AppColors.muted),
            )
          else
            for (final s in sessions)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '• ${context.formatLongDate(s.start)} · ${context.formatTime(s.start)}',
                ),
              ),
        ],
      ),
    );
  }
}
