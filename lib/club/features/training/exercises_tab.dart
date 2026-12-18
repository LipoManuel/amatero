import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';
import '../auth/auth_controller.dart';
import '../manage/manage_ui.dart';
import 'exercise_form_screen.dart';
import 'exercise_widgets.dart';
import 'planning_providers.dart';

/// "Ασκήσεις": the exercise library. Everyone reads; coaches/admins edit.
class ExercisesTab extends ConsumerStatefulWidget {
  const ExercisesTab({super.key});

  @override
  ConsumerState<ExercisesTab> createState() => _ExercisesTabState();
}

class _ExercisesTabState extends ConsumerState<ExercisesTab> {
  var _query = '';
  ExerciseCategory? _category;
  var _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final canManage = user.can(AppAction.manageTrainings);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              key: const Key('newExercise'),
              onPressed: () =>
                  pushForm<void>(context, const ExerciseFormScreen()),
              icon: const Icon(Icons.add_rounded),
              label: Text(l.exerciseNew),
            )
          : null,
      body: AsyncValueView(
        value: ref.watch(exercisesProvider),
        builder: (all) {
          final list = all
              .where(
                (e) =>
                    (_showArchived || !e.archived) &&
                    (_category == null || e.category == _category) &&
                    (_query.isEmpty ||
                        normalizeForSearch(
                          e.name,
                        ).contains(normalizeForSearch(_query))),
              )
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              TextField(
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: InputDecoration(
                  hintText: l.exerciseSearch,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(l.allCategories),
                        selected: _category == null,
                        onSelected: (_) => setState(() => _category = null),
                      ),
                    ),
                    for (final c in ExerciseCategory.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(c.label(l)),
                          selected: _category == c,
                          onSelected: (_) => setState(
                            () => _category = _category == c ? null : c,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (canManage)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.showArchived),
                  value: _showArchived,
                  onChanged: (v) => setState(() => _showArchived = v),
                ),
              const SizedBox(height: 4),
              if (list.isEmpty) EmptyNote(l.noExercises),
              for (final e in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ExerciseCard(exercise: e),
                ),
            ],
          );
        },
      ),
    );
  }
}
