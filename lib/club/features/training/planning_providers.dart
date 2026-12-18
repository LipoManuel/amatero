import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../data/repositories/repository_providers.dart';
import '../auth/auth_controller.dart';

String? _userId(Ref ref) =>
    ref.watch(authControllerProvider.select((member) => member?.id));

final planningRepositoryProvider = Provider<PlanningRepository>(
  (ref) => ref.watch(dataBackendProvider),
);

final templatesProvider = FutureProvider<List<TrainingTemplate>>((ref) {
  _userId(ref);
  return ref.watch(planningRepositoryProvider).fetchTemplates();
});

final exercisesProvider = FutureProvider<List<Exercise>>((ref) {
  _userId(ref);
  return ref.watch(planningRepositoryProvider).fetchExercises();
});

/// Signed URLs for exercise images, by storage path.
final exerciseImageUrlsProvider = FutureProvider<Map<String, String>>((
  ref,
) async {
  final exercises = await ref.watch(exercisesProvider.future);
  final paths = [
    for (final e in exercises)
      if (e.mediaType == ExerciseMedia.image && e.imagePath != null)
        e.imagePath!,
  ];
  return ref.watch(planningRepositoryProvider).exerciseImageUrls(paths);
});

final sessionPlanProvider =
    FutureProvider.family<List<SessionExercise>, String>((ref, sessionId) {
      _userId(ref);
      return ref.watch(planningRepositoryProvider).fetchSessionPlan(sessionId);
    });

/// Coach/admin: every player's statistics.
final playerStatsProvider = FutureProvider<List<PlayerStats>>((ref) {
  _userId(ref);
  return ref.watch(planningRepositoryProvider).fetchPlayerStats();
});

/// The signed-in member's own statistics (empty when not a playing member).
final myStatsProvider = FutureProvider<PlayerStats?>((ref) async {
  final id = _userId(ref);
  if (id == null) return null;
  final rows = await ref
      .watch(planningRepositoryProvider)
      .fetchPlayerStats(memberId: id);
  return rows.where((r) => r.memberId == id).firstOrNull;
});

/// Team averages shown next to a member's own numbers.
final teamAverageProvider = FutureProvider<TeamAverage>((ref) {
  _userId(ref);
  return ref.watch(planningRepositoryProvider).fetchTeamAverage();
});

final teamSessionStatsProvider = FutureProvider<List<SessionAttendanceStat>>((
  ref,
) {
  _userId(ref);
  return ref.watch(planningRepositoryProvider).fetchTeamSessionStats();
});

final planningActionsProvider = Provider<PlanningActions>(PlanningActions.new);

/// Coach/admin writes for the training area, refreshing what they change.
class PlanningActions {
  PlanningActions(this._ref);

  final Ref _ref;

  PlanningRepository get _repo => _ref.read(planningRepositoryProvider);

  void _refreshSessions() {
    _ref
      ..invalidate(sessionsProvider)
      ..invalidate(attendanceProvider)
      ..invalidate(attendanceCountsProvider)
      ..invalidate(announcementsProvider);
  }

  Future<void> saveTemplate(TrainingTemplate t) async {
    await _repo.saveTemplate(t);
    _ref.invalidate(templatesProvider);
  }

  Future<void> deleteTemplate(String id) async {
    await _repo.deleteTemplate(id);
    _ref.invalidate(templatesProvider);
  }

  Future<int> generateSessions(DateTime from, DateTime to) async {
    final created = await _repo.generateSessions(from, to);
    _refreshSessions();
    return created;
  }

  Future<void> moveSession(String id, DateTime start, DateTime end) async {
    await _repo.moveSession(id, start, end);
    _refreshSessions();
  }

  Future<void> cancelSession(
    String id, {
    required bool cancelled,
    String? reason,
  }) async {
    await _ref
        .read(trainingRepositoryProvider)
        .setSessionCancelled(id, cancelled: cancelled, reason: reason);
    _refreshSessions();
  }

  Future<void> deleteSession(String id) async {
    await _ref.read(trainingRepositoryProvider).deleteSession(id);
    _refreshSessions();
  }

  Future<void> setPlanPublished(
    String sessionId, {
    required bool published,
  }) async {
    await _repo.setPlanPublished(sessionId, published: published);
    _ref
      ..invalidate(sessionsProvider)
      ..invalidate(sessionPlanProvider(sessionId));
  }

  Future<void> saveSessionPlan(
    String sessionId,
    List<SessionExercise> items,
  ) async {
    await _repo.saveSessionPlan(sessionId, items);
    _ref.invalidate(sessionPlanProvider(sessionId));
  }

  Future<String> saveExercise(Exercise e) async {
    final id = await _repo.saveExercise(e);
    _ref.invalidate(exercisesProvider);
    return id;
  }

  /// Returns true when the exercise was archived instead of deleted.
  Future<bool> deleteOrArchiveExercise(String id) async {
    final archived = await _repo.deleteOrArchiveExercise(id);
    _ref.invalidate(exercisesProvider);
    return archived;
  }

  Future<void> setExerciseArchived(String id, {required bool archived}) async {
    await _repo.setExerciseArchived(id, archived: archived);
    _ref.invalidate(exercisesProvider);
  }

  Future<String> uploadExerciseImage(List<int> bytes, String fileName) =>
      _repo.uploadExerciseImage(bytes, fileName);

  /// "Υπενθύμιση": an announcement to players about [session].
  Future<void> sendReminder(String title, String body) async {
    await _ref
        .read(announcementRepositoryProvider)
        .createAnnouncement(
          title: title,
          body: body,
          audience: Audience.players,
        );
    _ref.invalidate(announcementsProvider);
  }

  void refreshStats() {
    _ref
      ..invalidate(playerStatsProvider)
      ..invalidate(myStatsProvider)
      ..invalidate(teamSessionStatsProvider);
  }
}
