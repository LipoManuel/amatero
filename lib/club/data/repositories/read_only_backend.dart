import '../models/models.dart';
import 'repositories.dart';

/// Why a write was refused: the signed-in member is a spectator (Θεατής),
/// a read-only demo account (migration 0015). The database refuses the same
/// writes; this stops them before they leave the app.
class ReadOnlyFailure extends AppFailure {
  const ReadOnlyFailure()
    : super(
        'Λειτουργία θεατή: μπορείς να δεις τα πάντα, αλλά δεν αποθηκεύεται '
        'καμία αλλαγή.',
        code: readOnlyCode,
      );

  static const readOnlyCode = 'read_only';
}

/// A [Backend] for spectators: every read goes to [_inner], every write
/// fails with [ReadOnlyFailure]. Sign-in and sign-out still work.
class ReadOnlyBackend implements Backend {
  ReadOnlyBackend(this._inner);

  final Backend _inner;

  Future<T> _refuse<T>() => Future<T>.error(const ReadOnlyFailure());

  // ---- Auth: the spectator's own login, not club data ----

  @override
  Future<Member> signIn({required String email, required String password}) =>
      _inner.signIn(email: email, password: password);

  @override
  Future<void> signOut() => _inner.signOut();

  @override
  Future<Member?> currentMember() => _inner.currentMember();

  @override
  Future<void> sendPasswordReset(String email) =>
      _inner.sendPasswordReset(email);

  @override
  Future<void> updatePassword(String password) =>
      _inner.updatePassword(password);

  @override
  Stream<AuthChange> get changes => _inner.changes;

  // ---- Reads: passed through ----

  @override
  Future<List<Member>> fetchMembers({bool includeInactive = false}) =>
      _inner.fetchMembers(includeInactive: includeInactive);

  @override
  Future<List<PlayerSeasonStats>> fetchPlayerSeasonStats(String memberId) =>
      _inner.fetchPlayerSeasonStats(memberId);

  @override
  Future<String?> playerPhotoUrl(String path) => _inner.playerPhotoUrl(path);

  @override
  Future<List<TrainingSession>> fetchSessions() => _inner.fetchSessions();

  @override
  Future<List<Attendance>> fetchAttendance() => _inner.fetchAttendance();

  @override
  Future<Map<String, AttendanceSummary>> fetchAttendanceCounts() =>
      _inner.fetchAttendanceCounts();

  @override
  Future<List<AbsenceNote>> fetchAbsenceNotes() => _inner.fetchAbsenceNotes();

  @override
  Future<List<FootballMatch>> fetchMatches() => _inner.fetchMatches();

  @override
  Future<List<StandingRow>> fetchStandings() => _inner.fetchStandings();

  @override
  Future<List<SquadCall>> fetchSquadCalls() => _inner.fetchSquadCalls();

  @override
  Future<List<CardRecord>> fetchCards() => _inner.fetchCards();

  @override
  Future<List<MatchAttendance>> fetchMatchAttendance() =>
      _inner.fetchMatchAttendance();

  @override
  Future<List<Team>> fetchTeams() => _inner.fetchTeams();

  @override
  Future<List<MatchEvent>> fetchMatchEvents() => _inner.fetchMatchEvents();

  @override
  Future<LeagueBaseline?> fetchLeagueBaseline({required String season}) =>
      _inner.fetchLeagueBaseline(season: season);

  @override
  Future<List<LeagueResult>> fetchLeagueResults() =>
      _inner.fetchLeagueResults();

  @override
  Future<List<CupResult>> fetchCupResults() => _inner.fetchCupResults();

  @override
  Future<Team?> fetchFinalFourSeed({required String season}) =>
      _inner.fetchFinalFourSeed(season: season);

  @override
  Future<List<RuleSection>> fetchSections() => _inner.fetchSections();

  @override
  Future<RulesVersion?> fetchCurrentVersion() => _inner.fetchCurrentVersion();

  @override
  Future<RuleAcceptance?> fetchAcceptance({
    required String memberId,
    required String versionId,
  }) => _inner.fetchAcceptance(memberId: memberId, versionId: versionId);

  @override
  Future<List<Announcement>> fetchAnnouncements() =>
      _inner.fetchAnnouncements();

  @override
  Future<ClubSettings> fetchSettings() => _inner.fetchSettings();

  @override
  Future<List<TrainingTemplate>> fetchTemplates() => _inner.fetchTemplates();

  @override
  Future<List<Exercise>> fetchExercises() => _inner.fetchExercises();

  @override
  Future<Map<String, String>> exerciseImageUrls(List<String> paths) =>
      _inner.exerciseImageUrls(paths);

  @override
  Future<List<SessionExercise>> fetchSessionPlan(String sessionId) =>
      _inner.fetchSessionPlan(sessionId);

  @override
  Future<List<PlayerStats>> fetchPlayerStats({String? memberId}) =>
      _inner.fetchPlayerStats(memberId: memberId);

  @override
  Future<List<SessionAttendanceStat>> fetchTeamSessionStats() =>
      _inner.fetchTeamSessionStats();

  @override
  Future<TeamAverage> fetchTeamAverage() => _inner.fetchTeamAverage();

  @override
  Future<List<String>> fetchSessionIdsUsingExercise(String exerciseId) =>
      _inner.fetchSessionIdsUsingExercise(exerciseId);

  @override
  Future<List<EquipmentItem>> fetchEquipmentItems() =>
      _inner.fetchEquipmentItems();

  @override
  Future<List<EquipmentIssue>> fetchEquipmentIssues() =>
      _inner.fetchEquipmentIssues();

  // ---- Writes: refused ----

  @override
  Future<CreatedMember> createMember(
    MemberInput input, {
    required PermissionLevel caller,
    bool sendInvite = false,
  }) => _refuse();

  @override
  Future<void> updateMember(
    String memberId,
    MemberInput input, {
    required PermissionLevel caller,
  }) => _refuse();

  @override
  Future<void> setMemberActive(String memberId, {required bool active}) =>
      _refuse();

  @override
  Future<String> resetMemberPassword(String memberId) => _refuse();

  @override
  Future<void> deleteMember(String memberId) => _refuse();

  @override
  Future<void> clearMustChangePassword(String memberId) => _refuse();

  @override
  Future<void> updatePlayerProfile(String memberId, PlayerProfileInput input) =>
      _refuse();

  @override
  Future<String> uploadPlayerPhoto(
    String memberId,
    List<int> bytes,
    String fileName,
  ) => _refuse();

  @override
  Future<void> removePlayerPhoto(String memberId) => _refuse();

  @override
  Future<void> setResponse({
    required String sessionId,
    required String memberId,
    required RsvpResponse response,
    String? lateEta,
  }) => _refuse();

  @override
  Future<void> setAbsenceNote({
    required String sessionId,
    required String memberId,
    AbsenceNote? note,
  }) => _refuse();

  @override
  Future<String> saveSession(TrainingInput input, {String? id}) => _refuse();

  @override
  Future<void> setSessionCancelled(
    String sessionId, {
    required bool cancelled,
    String? reason,
  }) => _refuse();

  @override
  Future<void> deleteSession(String sessionId) => _refuse();

  @override
  Future<void> setPresence({
    required String sessionId,
    required String memberId,
    required bool? present,
  }) => _refuse();

  @override
  Future<void> setMatchResponse({
    required String matchId,
    required String memberId,
    required RsvpResponse response,
  }) => _refuse();

  @override
  Future<CardRecord> addCard(CardRecord draft) => _refuse();

  @override
  Future<void> updateCard(CardRecord card) => _refuse();

  @override
  Future<void> deleteCard(String cardId) => _refuse();

  @override
  Future<void> saveTeam(Team team) => _refuse();

  @override
  Future<void> deleteTeam(String teamId) => _refuse();

  @override
  Future<String> uploadTeamCrest(List<int> bytes, String fileName) => _refuse();

  @override
  Future<String> saveMatch(MatchInput input, {String? id}) => _refuse();

  @override
  Future<void> deleteMatch(String matchId) => _refuse();

  @override
  Future<void> setScore(String matchId, {int? ourScore, int? theirScore}) =>
      _refuse();

  @override
  Future<void> setSquad(String matchId, Set<String> memberIds) => _refuse();

  @override
  Future<void> setSquadPublished(String matchId, {required bool published}) =>
      _refuse();

  @override
  Future<void> saveLineup(String matchId, LineupInput lineup) => _refuse();

  @override
  Future<void> setPlayed(
    String matchId,
    String memberId, {
    required bool played,
  }) => _refuse();

  @override
  Future<void> addMatchEvent(MatchEvent draft) => _refuse();

  @override
  Future<void> deleteMatchEvent(String eventId) => _refuse();

  @override
  Future<void> saveStanding(StandingRow row, {required String season}) =>
      _refuse();

  @override
  Future<void> deleteStanding(String standingId) => _refuse();

  @override
  Future<void> setLeagueBaseline(
    DateTime? countedUntil, {
    required String season,
  }) => _refuse();

  @override
  Future<void> saveLeagueResult(LeagueResultInput input, {String? id}) =>
      _refuse();

  @override
  Future<void> deleteLeagueResult(String id) => _refuse();

  @override
  Future<void> saveCupResult(CupResultInput input, {String? id}) => _refuse();

  @override
  Future<void> deleteCupResult(String id) => _refuse();

  @override
  Future<void> setFinalFourSeed(String? teamId, {required String season}) =>
      _refuse();

  @override
  Future<RuleAcceptance> accept({
    required String memberId,
    required String versionId,
  }) => _refuse();

  @override
  Future<void> saveSection(RuleSection section) => _refuse();

  @override
  Future<void> deleteSection(String sectionId) => _refuse();

  @override
  Future<void> reorderSections(List<String> sectionIds) => _refuse();

  @override
  Future<void> publishNewVersion(String versionLabel) => _refuse();

  @override
  Future<void> createAnnouncement({
    required String title,
    required String body,
    required Audience audience,
  }) => _refuse();

  @override
  Future<void> deleteAnnouncement(String announcementId) => _refuse();

  @override
  Future<void> saveSettings(ClubSettings settings) => _refuse();

  // The colour is a personal display choice; a spectator writes nothing.
  @override
  Future<void> setMyAppColor(String? hex) => _refuse();

  @override
  Future<void> saveTemplate(TrainingTemplate template) => _refuse();

  @override
  Future<void> deleteTemplate(String templateId) => _refuse();

  @override
  Future<int> generateSessions(DateTime from, DateTime to) => _refuse();

  @override
  Future<void> moveSession(String sessionId, DateTime start, DateTime end) =>
      _refuse();

  @override
  Future<void> setPlanPublished(String sessionId, {required bool published}) =>
      _refuse();

  @override
  Future<String> saveExercise(Exercise exercise) => _refuse();

  @override
  Future<bool> deleteOrArchiveExercise(String exerciseId) => _refuse();

  @override
  Future<void> setExerciseArchived(
    String exerciseId, {
    required bool archived,
  }) => _refuse();

  @override
  Future<String> uploadExerciseImage(List<int> bytes, String fileName) =>
      _refuse();

  @override
  Future<void> saveSessionPlan(String sessionId, List<SessionExercise> items) =>
      _refuse();

  @override
  Future<void> saveEquipmentItem(EquipmentItem item) => _refuse();

  @override
  Future<bool> deleteOrArchiveEquipmentItem(String itemId) => _refuse();

  @override
  Future<void> setEquipmentItemArchived(
    String itemId, {
    required bool archived,
  }) => _refuse();

  @override
  Future<void> addEquipmentIssues(List<EquipmentIssueInput> inputs) =>
      _refuse();

  @override
  Future<void> updateEquipmentIssue(
    String issueId,
    EquipmentIssueInput input,
  ) => _refuse();

  @override
  Future<void> setEquipmentReturned(String issueId, DateTime? returnedOn) =>
      _refuse();

  @override
  Future<void> deleteEquipmentIssue(String issueId) => _refuse();
}
