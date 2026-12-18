import '../models/models.dart';

// Abstract data sources. Two implementations exist:
//  - MockRepository (mock_repository.dart): in-memory placeholder data.
//  - SupabaseRepository (supabase_repository.dart): the real backend.
// repository_providers.dart picks one depending on env.json.

/// Auth events the app reacts to.
enum AuthChange {
  signedIn,
  signedOut,

  /// The user opened a password-reset link and must choose a new password.
  passwordRecovery,
}

enum AuthFailureReason { invalidCredentials, inactive }

/// Why a sign-in failed, independent of the backend.
class AuthFailure implements Exception {
  const AuthFailure(this.reason);

  final AuthFailureReason reason;
}

abstract interface class AuthRepository {
  /// Signs in and returns the member's profile.
  Future<Member> signIn({required String email, required String password});

  Future<void> signOut();

  /// The member of a session that is still valid (e.g. after a reload), or
  /// null when logged out.
  Future<Member?> currentMember();

  /// Emails a password-reset link.
  Future<void> sendPasswordReset(String email);

  /// Sets a new password for the signed-in user (invite or reset link).
  Future<void> updatePassword(String password);

  Stream<AuthChange> get changes;
}

abstract interface class MemberRepository {
  /// Active members, or everyone (for the management screen).
  Future<List<Member>> fetchMembers({bool includeInactive = false});

  // Writes go through the manage-member Edge Function (login accounts need
  // Supabase's admin API). [caller] decides which fields are sent.
  Future<CreatedMember> createMember(
    MemberInput input, {
    required PermissionLevel caller,
    bool sendInvite = false,
  });
  Future<void> updateMember(
    String memberId,
    MemberInput input, {
    required PermissionLevel caller,
  });
  Future<void> setMemberActive(String memberId, {required bool active});

  /// Returns the new temporary password.
  Future<String> resetMemberPassword(String memberId);
  Future<void> deleteMember(String memberId);

  /// After the member chose their own password.
  Future<void> clearMustChangePassword(String memberId);

  // ---- Player profile (migration 0008) ----

  /// Matches, goals, assists and cards of [memberId], one row per season.
  Future<List<PlayerSeasonStats>> fetchPlayerSeasonStats(String memberId);

  /// Writes height, weight, foot and (for a coach/admin) the club fields.
  Future<void> updatePlayerProfile(String memberId, PlayerProfileInput input);

  /// Uploads a new photo for [memberId] and makes it theirs. Returns its path.
  Future<String> uploadPlayerPhoto(
    String memberId,
    List<int> bytes,
    String fileName,
  );
  Future<void> removePlayerPhoto(String memberId);

  /// A URL to show a stored photo, or null when it can't be loaded.
  Future<String?> playerPhotoUrl(String path);
}

abstract interface class TrainingRepository {
  Future<List<TrainingSession>> fetchSessions();

  /// The rows the signed-in member may see: their own, or everyone's for
  /// captain, coach and admin.
  Future<List<Attendance>> fetchAttendance();

  /// RSVP totals per session id. Only admin, coach and captain get them
  /// (migration 0013); for everyone else the map is empty.
  Future<Map<String, AttendanceSummary>> fetchAttendanceCounts();

  /// [lateEta] ("HH:MM") goes with [RsvpResponse.late].
  Future<void> setResponse({
    required String sessionId,
    required String memberId,
    required RsvpResponse response,
    String? lateEta,
  });

  /// Reasons the member may read: their own, or all for coach/admin.
  Future<List<AbsenceNote>> fetchAbsenceNotes();

  /// Sets ([note] non-null) or clears the member's absence reason.
  Future<void> setAbsenceNote({
    required String sessionId,
    required String memberId,
    AbsenceNote? note,
  });

  /// Creates a session, or edits it when [id] is given. Returns the id.
  Future<String> saveSession(TrainingInput input, {String? id});
  Future<void> setSessionCancelled(
    String sessionId, {
    required bool cancelled,
    String? reason,
  });
  Future<void> deleteSession(String sessionId);

  /// Coach: was [memberId] actually there? null clears it.
  Future<void> setPresence({
    required String sessionId,
    required String memberId,
    required bool? present,
  });
}

abstract interface class MatchRepository {
  Future<List<FootballMatch>> fetchMatches();
  Future<List<StandingRow>> fetchStandings();
  Future<List<SquadCall>> fetchSquadCalls();
  Future<List<CardRecord>> fetchCards();

  /// Match answers the signed-in member may see: their own, or everyone's
  /// for admin, coach and captain (migration 0013).
  Future<List<MatchAttendance>> fetchMatchAttendance();

  /// Sets the member's answer for a match ([RsvpResponse.none] clears it).
  /// Closes [ClubSettings.matchRsvpLockHours] before kickoff.
  Future<void> setMatchResponse({
    required String matchId,
    required String memberId,
    required RsvpResponse response,
  });

  /// Stores a new card. The `id` of [draft] is ignored and a new one is given.
  Future<CardRecord> addCard(CardRecord draft);
  Future<void> updateCard(CardRecord card);
  Future<void> deleteCard(String cardId);

  // Opponents (admin)
  Future<List<Team>> fetchTeams();

  /// Creates a team when [Team.id] is empty, otherwise edits it.
  Future<void> saveTeam(Team team);
  Future<void> deleteTeam(String teamId);

  /// Uploads a crest image to the team-crests bucket and returns its public
  /// URL, ready for [Team.crestUrl]. Saving the team makes it theirs.
  Future<String> uploadTeamCrest(List<int> bytes, String fileName);

  // Fixtures (admin)
  Future<String> saveMatch(MatchInput input, {String? id});
  Future<void> deleteMatch(String matchId);

  // Match day (coach/admin)
  Future<void> setScore(String matchId, {int? ourScore, int? theirScore});
  Future<void> setSquad(String matchId, Set<String> memberIds);
  Future<void> setSquadPublished(String matchId, {required bool published});

  /// Formation, starting eleven and substitutes in one go (migration 0009).
  /// They replace the squad of the match.
  Future<void> saveLineup(String matchId, LineupInput lineup);
  Future<void> setPlayed(
    String matchId,
    String memberId, {
    required bool played,
  });
  Future<List<MatchEvent>> fetchMatchEvents();
  Future<void> addMatchEvent(MatchEvent draft);
  Future<void> deleteMatchEvent(String eventId);

  // League table (admin). Creates when [StandingRow.id] is empty.
  Future<void> saveStanding(StandingRow row, {required String season});
  Future<void> deleteStanding(String standingId);

  // League counting (migration 0014). The stored table is the starting
  // point; matches after the baseline day are added in the app.

  /// The baseline of [season], or null when the table is fully manual.
  Future<LeagueBaseline?> fetchLeagueBaseline({required String season});

  /// Sets the last day the stored table counts, or (null) turns counting off.
  Future<void> setLeagueBaseline(
    DateTime? countedUntil, {
    required String season,
  });

  /// Results of the league matches between two other teams.
  Future<List<LeagueResult>> fetchLeagueResults();
  Future<void> saveLeagueResult(LeagueResultInput input, {String? id});
  Future<void> deleteLeagueResult(String id);

  // Cup (migration 0010). The cup table is worked out from our cup matches
  // and the results of the other teams' matches.
  Future<List<CupResult>> fetchCupResults();
  Future<void> saveCupResult(CupResultInput input, {String? id});
  Future<void> deleteCupResult(String id);

  /// The team already in the cup's Final 4, or null.
  Future<Team?> fetchFinalFourSeed({required String season});

  /// Sets (or clears, with null) the team already in the Final 4 (admin).
  Future<void> setFinalFourSeed(String? teamId, {required String season});
}

abstract interface class RulesRepository {
  /// Sections of the current version, in order.
  Future<List<RuleSection>> fetchSections();
  Future<RulesVersion?> fetchCurrentVersion();
  Future<RuleAcceptance?> fetchAcceptance({
    required String memberId,
    required String versionId,
  });
  Future<RuleAcceptance> accept({
    required String memberId,
    required String versionId,
  });

  // Admin editing of the current version (no re-acceptance needed).
  /// Creates a section when [RuleSection.id] is empty, otherwise edits it.
  Future<void> saveSection(RuleSection section);
  Future<void> deleteSection(String sectionId);

  /// Rewrites sort_order to match [sectionIds].
  Future<void> reorderSections(List<String> sectionIds);

  /// Copies the current rules into a new version; everyone accepts again.
  Future<void> publishNewVersion(String versionLabel);
}

abstract interface class AnnouncementRepository {
  Future<List<Announcement>> fetchAnnouncements();
  Future<void> createAnnouncement({
    required String title,
    required String body,
    required Audience audience,
  });
  Future<void> deleteAnnouncement(String announcementId);
}

abstract interface class SettingsRepository {
  Future<ClubSettings> fetchSettings();
  Future<void> saveSettings(ClubSettings settings);

  /// The signed-in member's app colour among the club's kit colours
  /// ([ClubPalette.hex]), or null for the club default.
  Future<void> setMyAppColor(String? hex);
}

/// A write that failed, with a message for the user (already translated by
/// the server where it came from the manage-member function).
class AppFailure implements Exception {
  const AppFailure(this.message, {this.code, this.details});

  final String message;
  final String? code;

  /// Technical cause (error code, server text) for the "Λεπτομέρειες" view.
  final String? details;

  @override
  String toString() => message;
}

/// Training planning: weekly schedule, exercise library, session plans and
/// attendance statistics (migration 0006).
abstract interface class PlanningRepository {
  // Weekly schedule
  Future<List<TrainingTemplate>> fetchTemplates();

  /// Creates when [TrainingTemplate.id] is empty, otherwise edits.
  Future<void> saveTemplate(TrainingTemplate template);
  Future<void> deleteTemplate(String templateId);

  /// Creates the sessions of every active template in the date range.
  /// Never duplicates or overwrites existing sessions. Returns how many.
  Future<int> generateSessions(DateTime from, DateTime to);

  /// Moves a session; the original time is kept and players are told.
  Future<void> moveSession(String sessionId, DateTime start, DateTime end);
  Future<void> setPlanPublished(String sessionId, {required bool published});

  // Exercise library
  Future<List<Exercise>> fetchExercises();

  /// Creates when [Exercise.id] is empty, otherwise edits. Returns the id.
  Future<String> saveExercise(Exercise exercise);

  /// Deletes the exercise, or archives it when a plan already uses it.
  /// Returns true when it was archived.
  Future<bool> deleteOrArchiveExercise(String exerciseId);
  Future<void> setExerciseArchived(String exerciseId, {required bool archived});

  /// Uploads an image to the exercise-media bucket; returns its path.
  Future<String> uploadExerciseImage(List<int> bytes, String fileName);

  /// Short-lived URLs to show stored images, by path.
  Future<Map<String, String>> exerciseImageUrls(List<String> paths);

  // Session plans
  Future<List<SessionExercise>> fetchSessionPlan(String sessionId);

  /// Replaces the whole plan of [sessionId] with [items] (in order).
  Future<void> saveSessionPlan(String sessionId, List<SessionExercise> items);

  // Statistics (players only get their own row)
  Future<List<PlayerStats>> fetchPlayerStats({String? memberId});
  Future<List<SessionAttendanceStat>> fetchTeamSessionStats();

  /// Team averages every member may see.
  Future<TeamAverage> fetchTeamAverage();

  /// Ids of upcoming sessions whose (visible) plan uses [exerciseId].
  Future<List<String>> fetchSessionIdsUsingExercise(String exerciseId);
}

/// Kit the club hands out to its players (migration 0011). Only the admin
/// writes; players read their own hand-outs, coach and admin read all.
abstract interface class EquipmentRepository {
  /// Every kind of kit, archived ones included.
  Future<List<EquipmentItem>> fetchEquipmentItems();

  /// Creates when [EquipmentItem.id] is empty, otherwise edits.
  Future<void> saveEquipmentItem(EquipmentItem item);

  /// Deletes the item, or archives it when someone has received it.
  /// Returns true when it was archived.
  Future<bool> deleteOrArchiveEquipmentItem(String itemId);
  Future<void> setEquipmentItemArchived(
    String itemId, {
    required bool archived,
  });

  /// The hand-outs the signed-in member may see.
  Future<List<EquipmentIssue>> fetchEquipmentIssues();

  /// Records that each of [EquipmentIssueInput.memberId] received the item.
  Future<void> addEquipmentIssues(List<EquipmentIssueInput> inputs);
  Future<void> updateEquipmentIssue(String issueId, EquipmentIssueInput input);

  /// Marks it given back on [returnedOn], or still with the player (null).
  Future<void> setEquipmentReturned(String issueId, DateTime? returnedOn);
  Future<void> deleteEquipmentIssue(String issueId);
}

/// Everything the app needs from a backend.
abstract interface class Backend
    implements
        AuthRepository,
        MemberRepository,
        TrainingRepository,
        MatchRepository,
        RulesRepository,
        AnnouncementRepository,
        SettingsRepository,
        PlanningRepository,
        EquipmentRepository {}
