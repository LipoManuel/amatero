import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/permissions/permissions.dart';
import '../features/auth/auth_controller.dart';
import 'models/models.dart';
import 'repositories/repository_providers.dart';

// Every data provider watches the signed-in member's id, so it reloads when
// someone else logs in (Row Level Security shows each member different rows).
String? _userId(Ref ref) =>
    ref.watch(authControllerProvider.select((member) => member?.id));

/// Active members of the club. Spectator (read-only demo) accounts are left
/// out everywhere; only the management members list shows them, to the admin.
final membersProvider = FutureProvider<List<Member>>((ref) async {
  _userId(ref);
  final members = await ref.watch(memberRepositoryProvider).fetchMembers();
  return [
    for (final m in members)
      if (m.permissionLevel != PermissionLevel.spectator) m,
  ];
});

final sessionsProvider = FutureProvider<List<TrainingSession>>((ref) {
  _userId(ref);
  return ref.watch(trainingRepositoryProvider).fetchSessions();
});

final matchesProvider = FutureProvider<List<FootballMatch>>((ref) {
  _userId(ref);
  return ref.watch(matchRepositoryProvider).fetchMatches();
});

final standingsProvider = FutureProvider<List<StandingRow>>((ref) {
  _userId(ref);
  return ref.watch(matchRepositoryProvider).fetchStandings();
});

/// This season's league baseline, or null when the table is typed in by hand
/// (migration 0014).
final leagueBaselineProvider = FutureProvider<LeagueBaseline?>((ref) {
  _userId(ref);
  return ref
      .watch(matchRepositoryProvider)
      .fetchLeagueBaseline(season: seasonOf(DateTime.now()));
});

/// Results of the other teams' league matches (ours are in [matchesProvider]).
final leagueResultsProvider = FutureProvider<List<LeagueResult>>((ref) {
  _userId(ref);
  return ref.watch(matchRepositoryProvider).fetchLeagueResults();
});

/// The league table everyone sees: the stored table, plus the matches after
/// the baseline day when counting is on (see [computeLeagueTable]).
///
/// A function of the widget's [ref] rather than a provider of its own, so
/// that saving a row (which refreshes [standingsProvider]) never makes a
/// derived provider notify while the screen is building.
List<StandingRow> watchLeagueTable(WidgetRef ref) {
  final stored = ref.watch(standingsProvider).value ?? const <StandingRow>[];
  final baseline = ref.watch(leagueBaselineProvider).value;
  if (baseline == null) return stored;
  final teams = ref.watch(teamsProvider).value ?? const <Team>[];
  Team? us;
  for (final t in teams) {
    if (t.isUs) us = t;
  }
  return computeLeagueTable(
    stored: stored,
    baseline: baseline,
    us: us,
    ourMatches: ref.watch(matchesProvider).value ?? const <FootballMatch>[],
    others: ref.watch(leagueResultsProvider).value ?? const <LeagueResult>[],
  );
}

/// Our team and the opponents.
final teamsProvider = FutureProvider<List<Team>>((ref) {
  _userId(ref);
  return ref.watch(matchRepositoryProvider).fetchTeams();
});

/// Results of the other teams' cup matches (ours are in [matchesProvider]).
final cupResultsProvider = FutureProvider<List<CupResult>>((ref) {
  _userId(ref);
  return ref.watch(matchRepositoryProvider).fetchCupResults();
});

/// The team already in this season's cup Final 4, or null.
final finalFourSeedProvider = FutureProvider<Team?>((ref) {
  _userId(ref);
  return ref
      .watch(matchRepositoryProvider)
      .fetchFinalFourSeed(season: seasonOf(DateTime.now()));
});

final squadCallsProvider = FutureProvider<List<SquadCall>>((ref) {
  _userId(ref);
  return ref.watch(matchRepositoryProvider).fetchSquadCalls();
});

final announcementsProvider = FutureProvider<List<Announcement>>((ref) {
  _userId(ref);
  return ref.watch(announcementRepositoryProvider).fetchAnnouncements();
});

final clubSettingsProvider = FutureProvider<ClubSettings>((ref) {
  _userId(ref);
  return ref.watch(settingsRepositoryProvider).fetchSettings();
});

/// Whether the signed-in member may see who is coming (and how many): admin
/// (management), coach and captain. Other players only see their own answer.
final canViewAllAttendanceProvider = Provider<bool>(
  (ref) => ref.watch(
    authControllerProvider.select(
      (m) => m != null && m.can(AppAction.viewAllAttendance),
    ),
  ),
);

/// RSVP totals per session id, for admin, coach and captain only (the
/// database answers nobody else since migration 0013).
final attendanceCountsProvider = FutureProvider<Map<String, AttendanceSummary>>(
  (ref) async {
    _userId(ref);
    if (!ref.watch(canViewAllAttendanceProvider)) return const {};
    return ref.watch(trainingRepositoryProvider).fetchAttendanceCounts();
  },
);

/// Match answers visible to the signed-in member: their own, or everyone's
/// for admin, coach and captain (migration 0013).
final matchAttendanceProvider =
    AsyncNotifierProvider<MatchAttendanceController, List<MatchAttendance>>(
      MatchAttendanceController.new,
    );

class MatchAttendanceController extends AsyncNotifier<List<MatchAttendance>> {
  @override
  Future<List<MatchAttendance>> build() {
    _userId(ref);
    return ref.watch(matchRepositoryProvider).fetchMatchAttendance();
  }

  Future<void> respond({
    required String matchId,
    required String memberId,
    required RsvpResponse response,
  }) async {
    final repo = ref.read(matchRepositoryProvider);
    await repo.setMatchResponse(
      matchId: matchId,
      memberId: memberId,
      response: response,
    );
    state = AsyncData(await repo.fetchMatchAttendance());
  }
}

/// The member's answer for a match.
RsvpResponse matchResponseOf(
  String matchId,
  String memberId,
  List<MatchAttendance> rows,
) {
  for (final a in rows) {
    if (a.matchId == matchId && a.memberId == memberId) return a.response;
  }
  return RsvpResponse.none;
}

/// Absence reasons the member may read (own; coach/admin: all).
final absenceNotesProvider = FutureProvider<List<AbsenceNote>>((ref) {
  _userId(ref);
  return ref.watch(trainingRepositoryProvider).fetchAbsenceNotes();
});

/// Attendance rows visible to the signed-in member: their own, or everyone's
/// for captain, coach and admin.
final attendanceProvider =
    AsyncNotifierProvider<AttendanceController, List<Attendance>>(
      AttendanceController.new,
    );

class AttendanceController extends AsyncNotifier<List<Attendance>> {
  @override
  Future<List<Attendance>> build() {
    _userId(ref);
    return ref.watch(trainingRepositoryProvider).fetchAttendance();
  }

  Future<void> respond({
    required String sessionId,
    required String memberId,
    required RsvpResponse response,
    String? lateEta,
    AbsenceNote? absence,
  }) async {
    final repo = ref.read(trainingRepositoryProvider);
    await repo.setResponse(
      sessionId: sessionId,
      memberId: memberId,
      response: response,
      lateEta: lateEta,
    );
    // The reason goes with "Δεν μπορώ" and is removed otherwise.
    if (absence != null || response != RsvpResponse.no) {
      await repo.setAbsenceNote(
        sessionId: sessionId,
        memberId: memberId,
        note: response == RsvpResponse.no ? absence : null,
      );
      ref.invalidate(absenceNotesProvider);
    }
    ref.invalidate(attendanceCountsProvider);
    state = AsyncData(await repo.fetchAttendance());
  }
}

final cardsProvider = AsyncNotifierProvider<CardsController, List<CardRecord>>(
  CardsController.new,
);

class CardsController extends AsyncNotifier<List<CardRecord>> {
  @override
  Future<List<CardRecord>> build() {
    _userId(ref);
    return ref.watch(matchRepositoryProvider).fetchCards();
  }

  Future<void> add(CardRecord draft) async {
    final repo = ref.read(matchRepositoryProvider);
    await repo.addCard(draft);
    // Suspensions are worked out from cards.
    ref.invalidate(membersProvider);
    state = AsyncData(await repo.fetchCards());
  }
}

// ---- Pure helpers shared by several screens ----

/// The next match that hasn't been played, optionally for one competition.
FootballMatch? nextMatchOf(
  Iterable<FootballMatch> matches, {
  Competition? competition,
}) {
  final upcoming =
      matches
          .where(
            (m) =>
                !m.isPlayed &&
                (competition == null || m.competition == competition),
          )
          .toList()
        ..sort((a, b) => a.kickoff.compareTo(b.kickoff));
  return upcoming.isEmpty ? null : upcoming.first;
}

/// Sessions that haven't ended. Cancelled ones are left out unless
/// [includeCancelled] (management screens).
List<TrainingSession> upcomingSessionsOf(
  Iterable<TrainingSession> sessions,
  DateTime now, {
  bool includeCancelled = false,
}) =>
    sessions
        .where((s) => s.end.isAfter(now) && (includeCancelled || !s.cancelled))
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));

List<TrainingSession> pastSessionsOf(
  Iterable<TrainingSession> sessions,
  DateTime now, {
  bool includeCancelled = false,
}) =>
    sessions
        .where((s) => !s.end.isAfter(now) && (includeCancelled || !s.cancelled))
        .toList()
      ..sort((a, b) => b.start.compareTo(a.start));

RsvpResponse responseOf(
  String sessionId,
  String memberId,
  List<Attendance> attendance,
) {
  for (final a in attendance) {
    if (a.sessionId == sessionId && a.memberId == memberId) return a.response;
  }
  return RsvpResponse.none;
}

({int yellow, int red}) cardCountsOf(String memberId, List<CardRecord> cards) {
  var yellow = 0;
  var red = 0;
  for (final c in cards) {
    if (c.memberId != memberId) continue;
    if (c.type == CardType.yellow) yellow++;
    if (c.type == CardType.red) red++;
  }
  return (yellow: yellow, red: red);
}
