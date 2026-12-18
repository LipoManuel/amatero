import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/data_providers.dart';

export '../../data/data_providers.dart' show teamsProvider;
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../data/repositories/repository_providers.dart';
import '../auth/auth_controller.dart';
import '../rules/rules_providers.dart';

String? _userId(Ref ref) =>
    ref.watch(authControllerProvider.select((member) => member?.id));

/// Every member, including deactivated ones (management only).
final allMembersProvider = FutureProvider<List<Member>>((ref) {
  _userId(ref);
  return ref
      .watch(memberRepositoryProvider)
      .fetchMembers(includeInactive: true);
});

final matchEventsProvider = FutureProvider<List<MatchEvent>>((ref) {
  _userId(ref);
  return ref.watch(matchRepositoryProvider).fetchMatchEvents();
});

final manageActionsProvider = Provider<ManageActions>(ManageActions.new);

/// All management writes. Each one refreshes the data it changed.
class ManageActions {
  ManageActions(this._ref);

  final Ref _ref;

  PermissionLevel get _caller =>
      _ref.read(authControllerProvider)?.permissionLevel ??
      PermissionLevel.player;

  void _refreshMembers() {
    _ref
      ..invalidate(allMembersProvider)
      ..invalidate(membersProvider)
      ..invalidate(attendanceCountsProvider);
  }

  void _refreshTrainings() {
    _ref
      ..invalidate(sessionsProvider)
      ..invalidate(attendanceProvider)
      ..invalidate(attendanceCountsProvider);
  }

  void _refreshMatches() {
    _ref
      ..invalidate(matchesProvider)
      ..invalidate(squadCallsProvider)
      ..invalidate(matchEventsProvider)
      ..invalidate(cardsProvider)
      ..invalidate(membersProvider);
  }

  // ---- Members ----

  Future<CreatedMember> createMember(
    MemberInput input, {
    bool sendInvite = false,
  }) async {
    final created = await _ref
        .read(memberRepositoryProvider)
        .createMember(input, caller: _caller, sendInvite: sendInvite);
    _refreshMembers();
    return created;
  }

  Future<void> updateMember(String id, MemberInput input) async {
    await _ref
        .read(memberRepositoryProvider)
        .updateMember(id, input, caller: _caller);
    _refreshMembers();
  }

  Future<void> setMemberActive(String id, {required bool active}) async {
    await _ref
        .read(memberRepositoryProvider)
        .setMemberActive(id, active: active);
    _refreshMembers();
  }

  Future<String> resetMemberPassword(String id) async {
    final password = await _ref
        .read(memberRepositoryProvider)
        .resetMemberPassword(id);
    _refreshMembers();
    return password;
  }

  Future<void> deleteMember(String id) async {
    await _ref.read(memberRepositoryProvider).deleteMember(id);
    _refreshMembers();
    _refreshTrainings();
    _refreshMatches();
  }

  // ---- Trainings ----

  Future<void> saveSession(TrainingInput input, {String? id}) async {
    await _ref.read(trainingRepositoryProvider).saveSession(input, id: id);
    _refreshTrainings();
  }

  Future<void> setSessionCancelled(String id, {required bool cancelled}) async {
    await _ref
        .read(trainingRepositoryProvider)
        .setSessionCancelled(id, cancelled: cancelled);
    _refreshTrainings();
  }

  Future<void> deleteSession(String id) async {
    await _ref.read(trainingRepositoryProvider).deleteSession(id);
    _refreshTrainings();
  }

  Future<void> setPresence(
    String sessionId,
    String memberId,
    bool? present,
  ) async {
    await _ref
        .read(trainingRepositoryProvider)
        .setPresence(
          sessionId: sessionId,
          memberId: memberId,
          present: present,
        );
    _refreshTrainings();
  }

  // ---- Matches ----

  MatchRepository get _matchRepo => _ref.read(matchRepositoryProvider);

  Future<void> saveMatch(MatchInput input, {String? id}) async {
    await _matchRepo.saveMatch(input, id: id);
    _refreshMatches();
  }

  Future<void> deleteMatch(String id) async {
    await _matchRepo.deleteMatch(id);
    _refreshMatches();
  }

  Future<void> setScore(String id, {int? ourScore, int? theirScore}) async {
    await _matchRepo.setScore(id, ourScore: ourScore, theirScore: theirScore);
    _refreshMatches();
  }

  Future<void> setSquad(String matchId, Set<String> memberIds) async {
    await _matchRepo.setSquad(matchId, memberIds);
    _refreshMatches();
  }

  Future<void> setSquadPublished(
    String matchId, {
    required bool published,
  }) async {
    await _matchRepo.setSquadPublished(matchId, published: published);
    _refreshMatches();
  }

  Future<void> saveLineup(String matchId, LineupInput lineup) async {
    await _matchRepo.saveLineup(matchId, lineup);
    _refreshMatches();
  }

  /// Saves the lineup and makes it visible to the players.
  Future<void> publishLineup(String matchId, LineupInput lineup) async {
    await _matchRepo.saveLineup(matchId, lineup);
    await _matchRepo.setSquadPublished(matchId, published: true);
    _refreshMatches();
  }

  Future<void> setPlayed(
    String matchId,
    String memberId, {
    required bool played,
  }) async {
    await _matchRepo.setPlayed(matchId, memberId, played: played);
    _refreshMatches();
  }

  Future<void> addMatchEvent(MatchEvent draft) async {
    await _matchRepo.addMatchEvent(draft);
    _refreshMatches();
  }

  Future<void> deleteMatchEvent(String id) async {
    await _matchRepo.deleteMatchEvent(id);
    _refreshMatches();
  }

  Future<void> addCard(CardRecord draft) async {
    await _ref.read(cardsProvider.notifier).add(draft);
    _refreshMatches();
  }

  Future<void> updateCard(CardRecord card) async {
    await _matchRepo.updateCard(card);
    _refreshMatches();
  }

  Future<void> deleteCard(String id) async {
    await _matchRepo.deleteCard(id);
    _refreshMatches();
  }

  // ---- Teams & standings ----

  Future<void> saveTeam(Team team) async {
    await _matchRepo.saveTeam(team);
    _ref
      ..invalidate(teamsProvider)
      ..invalidate(matchesProvider)
      ..invalidate(standingsProvider);
  }

  /// Uploads a crest image; returns the URL to save on the team.
  Future<String> uploadTeamCrest(List<int> bytes, String fileName) =>
      _matchRepo.uploadTeamCrest(bytes, fileName);

  Future<void> deleteTeam(String id) async {
    await _matchRepo.deleteTeam(id);
    _ref
      ..invalidate(teamsProvider)
      ..invalidate(standingsProvider)
      ..invalidate(leagueResultsProvider);
  }

  Future<void> saveStanding(StandingRow row) async {
    await _matchRepo.saveStanding(row, season: seasonOf(DateTime.now()));
    _ref.invalidate(standingsProvider);
  }

  Future<void> deleteStanding(String id) async {
    await _matchRepo.deleteStanding(id);
    _ref.invalidate(standingsProvider);
  }

  /// Turns counting on from the day after [countedUntil], or off (null).
  Future<void> setLeagueBaseline(DateTime? countedUntil) async {
    await _matchRepo.setLeagueBaseline(
      countedUntil,
      season: seasonOf(DateTime.now()),
    );
    _ref.invalidate(leagueBaselineProvider);
  }

  Future<void> saveLeagueResult(LeagueResultInput input, {String? id}) async {
    await _matchRepo.saveLeagueResult(input, id: id);
    _ref.invalidate(leagueResultsProvider);
  }

  Future<void> deleteLeagueResult(String id) async {
    await _matchRepo.deleteLeagueResult(id);
    _ref.invalidate(leagueResultsProvider);
  }

  /// Saves a whole league round of the other teams (our own match comes
  /// from Matches). Matches without a score are fixtures: they count once
  /// the score is filled in.
  Future<void> saveLeagueRound(LeagueRoundInput input) async {
    for (final f in input.fixtures) {
      await _matchRepo.saveLeagueResult(
        LeagueResultInput(
          season: input.season,
          roundLabel: input.roundLabel,
          homeTeamId: f.homeTeamId,
          awayTeamId: f.awayTeamId,
          kickoff: input.date,
          homeScore: f.homeScore,
          awayScore: f.awayScore,
        ),
        id: f.resultId,
      );
    }
    for (final id in input.removedResultIds) {
      await _matchRepo.deleteLeagueResult(id);
    }
    _ref.invalidate(leagueResultsProvider);
  }

  Future<void> saveCupResult(CupResultInput input, {String? id}) async {
    await _matchRepo.saveCupResult(input, id: id);
    _ref.invalidate(cupResultsProvider);
  }

  Future<void> deleteCupResult(String id) async {
    await _matchRepo.deleteCupResult(id);
    _ref.invalidate(cupResultsProvider);
  }

  Future<void> setFinalFourSeed(String? teamId) async {
    await _matchRepo.setFinalFourSeed(teamId, season: seasonOf(DateTime.now()));
    _ref.invalidate(finalFourSeedProvider);
  }

  // ---- Announcements ----

  Future<void> createAnnouncement({
    required String title,
    required String body,
    required Audience audience,
  }) async {
    await _ref
        .read(announcementRepositoryProvider)
        .createAnnouncement(title: title, body: body, audience: audience);
    _ref.invalidate(announcementsProvider);
  }

  Future<void> deleteAnnouncement(String id) async {
    await _ref.read(announcementRepositoryProvider).deleteAnnouncement(id);
    _ref.invalidate(announcementsProvider);
  }

  // ---- Rules ----

  void _refreshRules() {
    _ref
      ..invalidate(ruleSectionsProvider)
      ..invalidate(rulesVersionProvider)
      ..invalidate(ruleAcceptanceProvider);
  }

  Future<void> saveSection(RuleSection section) async {
    await _ref.read(rulesRepositoryProvider).saveSection(section);
    _refreshRules();
  }

  Future<void> deleteSection(String id) async {
    await _ref.read(rulesRepositoryProvider).deleteSection(id);
    _refreshRules();
  }

  Future<void> reorderSections(List<String> ids) async {
    await _ref.read(rulesRepositoryProvider).reorderSections(ids);
    _refreshRules();
  }

  Future<void> publishRulesVersion(String label) async {
    await _ref.read(rulesRepositoryProvider).publishNewVersion(label);
    _refreshRules();
  }

  // ---- Settings ----

  Future<void> saveSettings(ClubSettings settings) async {
    await _ref.read(settingsRepositoryProvider).saveSettings(settings);
    _ref
      ..invalidate(clubSettingsProvider)
      ..invalidate(membersProvider);
  }
}
