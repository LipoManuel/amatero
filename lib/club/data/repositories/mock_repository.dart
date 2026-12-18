import '../../core/permissions/permissions.dart';
import '../models/models.dart';
import 'mock_data.dart';
import 'repositories.dart';

/// In-memory implementation of every repository, backed by [MockData].
/// Used when env.json has no Supabase credentials (and in widget tests).
/// Changes live only until the app restarts. Member management mirrors the
/// manage-member Edge Function's rules (coach: players only).
class MockRepository implements Backend {
  MockRepository(DateTime now) : _data = MockData(now) {
    _seedPlanning(now);
    _seedMatchAttendance(now);
  }

  /// An almost empty backend, for testing empty states.
  MockRepository.empty(DateTime now) : _data = MockData.empty(now);

  final MockData _data;
  final _acceptances = <String, RuleAcceptance>{};
  var _settings = const ClubSettings(rsvpLockHours: 0);
  var _nextId = 1000;
  String? _signedInId;

  String _id(String prefix) => '$prefix${_nextId++}';

  Member? get _me {
    for (final m in _data.members) {
      if (m.id == _signedInId) return m;
    }
    return null;
  }

  // ---- Auth ----

  @override
  Future<Member> signIn({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw ArgumentError('Empty credentials');
    }
    _signedInId = MockData.currentUserId;
    return _me!;
  }

  @override
  Future<void> signOut() async => _signedInId = null;

  @override
  Future<Member?> currentMember() async => _me;

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> updatePassword(String password) async {}

  @override
  Stream<AuthChange> get changes => const Stream.empty();

  // ---- Members ----

  @override
  Future<List<Member>> fetchMembers({bool includeInactive = false}) async =>
      List.unmodifiable(
        _data.members.where((m) => includeInactive || m.active),
      );

  Member _member(String id) => _data.members.firstWhere(
    (m) => m.id == id,
    orElse: () => throw const AppFailure('Το μέλος δεν βρέθηκε.'),
  );

  void _replaceMember(Member updated) {
    final i = _data.members.indexWhere((m) => m.id == updated.id);
    _data.members[i] = updated;
  }

  void _assertCanManage(PermissionLevel caller, Member target) {
    if (caller == PermissionLevel.admin) return;
    if (caller != PermissionLevel.coach ||
        target.permissionLevel != PermissionLevel.player ||
        target.id == _signedInId) {
      throw const AppFailure(
        'Ο προπονητής μπορεί να διαχειριστεί μόνο παίκτες.',
      );
    }
  }

  void _assertShirtFree(int? shirt, {String? exceptId}) {
    if (shirt == null) return;
    for (final m in _data.members) {
      if (m.active && m.shirtNumber == shirt && m.id != exceptId) {
        throw AppFailure(
          'Το νούμερο $shirt το φοράει ήδη ${m.fullName}.',
          code: 'duplicate_shirt_number',
        );
      }
    }
  }

  Member _apply(Member m, MemberInput input, {required bool isAdmin}) {
    final injured = input.isInjured ?? m.isInjured;
    final level = isAdmin
        ? (input.level ?? m.permissionLevel)
        : m.permissionLevel;
    return m.copyWithProfile(
      fullName: input.fullName ?? m.fullName,
      title: isAdmin ? (input.title ?? '') : m.title,
      permissionLevel: level,
      shirtNumber: () => input.shirtNumber,
      position: () => input.position,
      phone: () => input.phone,
      email: () => isAdmin ? (input.email ?? m.email) : m.email,
      tags: {
        if (level == PermissionLevel.captain) MemberTag.captain,
        if (injured) MemberTag.injured,
        if (m.tags.contains(MemberTag.suspended)) MemberTag.suspended,
      },
    );
  }

  @override
  Future<CreatedMember> createMember(
    MemberInput input, {
    required PermissionLevel caller,
    bool sendInvite = false,
  }) async {
    final level = caller == PermissionLevel.coach
        ? PermissionLevel.player
        : (input.level ?? PermissionLevel.player);
    if (caller != PermissionLevel.admin && caller != PermissionLevel.coach) {
      throw const AppFailure('Δεν έχεις δικαίωμα για αυτή την ενέργεια.');
    }
    final email = input.email?.trim().toLowerCase() ?? '';
    if (_data.members.any((m) => m.email?.toLowerCase() == email)) {
      throw const AppFailure(
        'Υπάρχει ήδη μέλος με αυτό το email.',
        code: 'duplicate_email',
      );
    }
    _assertShirtFree(input.shirtNumber);
    final id = _id('m');
    final blank = Member(
      id: id,
      fullName: '',
      title: '',
      permissionLevel: level,
      email: email,
      mustChangePassword: true,
    );
    var created = _apply(
      blank,
      input,
      isAdmin: caller == PermissionLevel.admin,
    );
    if (caller == PermissionLevel.coach) {
      created = _apply(
        blank,
        input,
        isAdmin: false,
      ).copyWith(title: 'Ποδοσφαιριστής');
    }
    _data.members.add(created);
    return CreatedMember(
      memberId: id,
      temporaryPassword: sendInvite ? null : 'Temp${_nextId}Pass',
    );
  }

  @override
  Future<void> updateMember(
    String memberId,
    MemberInput input, {
    required PermissionLevel caller,
  }) async {
    final target = _member(memberId);
    _assertCanManage(caller, target);
    _assertShirtFree(input.shirtNumber, exceptId: memberId);
    _replaceMember(
      _apply(target, input, isAdmin: caller == PermissionLevel.admin),
    );
  }

  @override
  Future<void> setMemberActive(String memberId, {required bool active}) async {
    final m = _member(memberId);
    _replaceMember(m.copyWith(active: active));
  }

  @override
  Future<String> resetMemberPassword(String memberId) async {
    _replaceMember(_member(memberId).copyWith(mustChangePassword: true));
    return 'Temp${_nextId++}Pass';
  }

  @override
  Future<void> deleteMember(String memberId) async {
    if (memberId == _signedInId) {
      throw const AppFailure('Δεν μπορείς να διαγράψεις τον εαυτό σου.');
    }
    _data.members.removeWhere((m) => m.id == memberId);
    _data.attendance.removeWhere((a) => a.memberId == memberId);
    _data.cards.removeWhere((c) => c.memberId == memberId);
  }

  @override
  Future<void> clearMustChangePassword(String memberId) async {
    _replaceMember(_member(memberId).copyWith(mustChangePassword: false));
  }

  // ---- Player profile ----

  final _photos = <String, List<int>>{};

  /// Mirrors the profile guard of migration 0008.
  void _assertCanEditProfile(Member target, {required bool clubFields}) {
    final me = _me;
    final level = me?.permissionLevel;
    final own = me?.id == target.id;
    final coachOnPlayer =
        level == PermissionLevel.coach &&
        target.permissionLevel == PermissionLevel.player &&
        !own;
    final allowed =
        level == PermissionLevel.admin || coachOnPlayer || (own && !clubFields);
    if (!allowed) {
      throw const AppFailure('Δεν έχεις δικαίωμα να αλλάξεις αυτό το προφίλ.');
    }
  }

  @override
  Future<List<PlayerSeasonStats>> fetchPlayerSeasonStats(
    String memberId,
  ) async {
    final m = _member(memberId);
    final current = seasonOf(_data.today);
    var yellows = 0, reds = 0;
    for (final c in _data.cards.where((c) => c.memberId == memberId)) {
      if (c.type == CardType.yellow) yellows++;
      if (c.type == CardType.red) reds++;
    }
    final rows = [
      PlayerSeasonStats(
        season: current,
        matchesPlayed: m.matchesPlayed,
        goals: m.goals,
        assists: m.assists,
        yellowCards: yellows,
        redCards: reds,
      ),
    ];
    // Made-up earlier seasons, since the member joined (at most 4).
    final joined = m.joinedOn;
    if (m.isPlayer && joined != null) {
      final n = m.shirtNumber!;
      final attacking =
          m.position?.group == PositionGroup.forwards ||
          m.position?.group == PositionGroup.midfielders;
      final start = int.parse(current.substring(0, 4));
      for (var i = 1; i <= 4; i++) {
        final year = start - i;
        if (seasonOf(joined).compareTo(seasonOf(DateTime(year, 9))) > 0) {
          break;
        }
        final matches = 12 + (n * 7 + i * 5) % 11;
        rows.add(
          PlayerSeasonStats(
            season: seasonOf(DateTime(year, 9)),
            matchesPlayed: matches,
            goals: attacking ? (n + i * 3) % 9 : (n + i) % 2,
            assists: attacking ? (n * 2 + i) % 7 : (n + i) % 3,
            yellowCards: (n + i * 2) % 5,
            redCards: (n + i) % 7 == 0 ? 1 : 0,
          ),
        );
      }
    }
    return rows;
  }

  @override
  Future<void> updatePlayerProfile(
    String memberId,
    PlayerProfileInput input,
  ) async {
    final target = _member(memberId);
    _assertCanEditProfile(target, clubFields: input.includeClubFields);
    var updated = target.copyWithProfile(
      heightCm: () => input.heightCm,
      weightKg: () => input.weightKg,
      preferredFoot: () => input.preferredFoot,
    );
    if (input.includeClubFields) {
      updated = updated.copyWithProfile(
        joinedOn: () => input.joinedOn,
        favouritePositions: input.favouritePositions,
        alternativePositions: input.alternativePositions,
      );
    }
    _replaceMember(updated);
  }

  @override
  Future<String> uploadPlayerPhoto(
    String memberId,
    List<int> bytes,
    String fileName,
  ) async {
    final target = _member(memberId);
    _assertCanEditProfile(target, clubFields: false);
    final path = '$memberId/${_nextId++}.jpg';
    _photos[path] = bytes;
    _replaceMember(target.copyWithProfile(photoPath: () => path));
    return path;
  }

  @override
  Future<void> removePlayerPhoto(String memberId) async {
    final target = _member(memberId);
    _assertCanEditProfile(target, clubFields: false);
    _photos.remove(target.photoPath);
    _replaceMember(target.copyWithProfile(photoPath: () => null));
  }

  @override
  Future<String?> playerPhotoUrl(String path) async {
    final bytes = _photos[path];
    if (bytes == null) return null;
    return Uri.dataFromBytes(bytes, mimeType: 'image/jpeg').toString();
  }

  // ---- Training ----

  @override
  Future<List<TrainingSession>> fetchSessions() async =>
      List.unmodifiable(_data.sessions);

  @override
  Future<List<Attendance>> fetchAttendance() async =>
      List.unmodifiable(_data.attendance);

  @override
  Future<Map<String, AttendanceSummary>> fetchAttendanceCounts() async {
    final counted = _data.members
        .where((m) => m.active && countsInAttendance(m))
        .map((m) => m.id)
        .toSet();
    return {
      for (final session in _data.sessions)
        session.id: _summarize(session.id, counted),
    };
  }

  AttendanceSummary _summarize(String sessionId, Set<String> counted) {
    var yes = 0;
    var no = 0;
    var late = 0;
    for (final a in _data.attendance) {
      if (a.sessionId != sessionId || !counted.contains(a.memberId)) continue;
      if (a.response.isComing) yes++;
      if (a.response == RsvpResponse.late) late++;
      if (a.response == RsvpResponse.no) no++;
    }
    return AttendanceSummary(
      yes: yes,
      no: no,
      none: counted.length - yes - no,
      late: late,
    );
  }

  int _attendanceIndex(String sessionId, String memberId) => _data.attendance
      .indexWhere((a) => a.sessionId == sessionId && a.memberId == memberId);

  @override
  Future<void> setResponse({
    required String sessionId,
    required String memberId,
    required RsvpResponse response,
    String? lateEta,
  }) async {
    _assertNotLocked(sessionId);
    final i = _attendanceIndex(sessionId, memberId);
    if (i == -1) {
      _data.attendance.add(
        Attendance(
          memberId: memberId,
          sessionId: sessionId,
          response: response,
          lateEta: response == RsvpResponse.late ? lateEta : null,
        ),
      );
    } else {
      _data.attendance[i] = _data.attendance[i].copyWith(
        response: response,
        lateEta: lateEta,
      );
    }
  }

  bool get _isManager {
    final level = _me?.permissionLevel;
    return level == PermissionLevel.admin || level == PermissionLevel.coach;
  }

  /// Same rule as the database trigger (0007).
  void _assertNotLocked(String sessionId) {
    if (_isManager) return;
    final s = _data.sessions.where((s) => s.id == sessionId).firstOrNull;
    if (s != null && _settings.isLocked(s.start)) {
      throw const AppFailure(
        'Οι απαντήσεις για αυτή την προπόνηση έκλεισαν. Επικοινώνησε με τον προπονητή.',
        code: 'rsvp_locked',
      );
    }
  }

  final _absenceNotes = <AbsenceNote>[];

  @override
  Future<List<AbsenceNote>> fetchAbsenceNotes() async => List.unmodifiable(
    _absenceNotes.where((n) => _isManager || n.memberId == _signedInId),
  );

  @override
  Future<void> setAbsenceNote({
    required String sessionId,
    required String memberId,
    AbsenceNote? note,
  }) async {
    _assertNotLocked(sessionId);
    _absenceNotes.removeWhere(
      (n) => n.sessionId == sessionId && n.memberId == memberId,
    );
    if (note != null) _absenceNotes.add(note);
  }

  @override
  Future<void> setPresence({
    required String sessionId,
    required String memberId,
    required bool? present,
  }) async {
    final i = _attendanceIndex(sessionId, memberId);
    final old = i == -1 ? null : _data.attendance[i];
    final updated = Attendance(
      memberId: memberId,
      sessionId: sessionId,
      response: old?.response ?? RsvpResponse.none,
      present: present,
    );
    if (i == -1) {
      _data.attendance.add(updated);
    } else {
      _data.attendance[i] = updated;
    }
  }

  @override
  Future<String> saveSession(TrainingInput input, {String? id}) async {
    final i = _data.sessions.indexWhere((s) => s.id == id);
    if (i == -1) {
      final session = TrainingSession(
        id: id ?? _id('t'),
        start: input.start,
        end: input.end,
        place: input.place,
        focus: input.focus ?? '',
        coachNote: input.coachNote,
        bringNotes: input.bringNotes,
      );
      _data.sessions.add(session);
      if (session.start.isAfter(DateTime.now())) {
        _announce(
          'Νέα προπόνηση',
          'Προστέθηκε προπόνηση: ${_label(session.start)} · ${session.place}.',
        );
      }
      return session.id;
    }
    final old = _data.sessions[i];
    _data.sessions[i] = _moved(
      TrainingSession(
        id: old.id,
        start: old.start,
        end: old.end,
        place: input.place,
        focus: input.focus ?? '',
        coachNote: input.coachNote,
        cancelled: old.cancelled,
        cancelReason: old.cancelReason,
        templateId: old.templateId,
        originalStart: old.originalStart,
        moved: old.moved,
        planPublished: old.planPublished,
        bringNotes: input.bringNotes ?? old.bringNotes,
      ),
      input.start,
      input.end,
    );
    return old.id;
  }

  /// Same as the database trigger: keep the first original start.
  TrainingSession _moved(TrainingSession s, DateTime start, DateTime end) {
    if (start == s.start) return s.copyWith(end: end);
    final original = s.originalStart ?? s.start;
    return s.copyWith(
      start: start,
      end: end,
      originalStart: original,
      moved: start != original,
    );
  }

  void _announce(String title, String body) => _data.announcements.add(
    Announcement(
      id: _id('a'),
      title: title,
      body: body,
      author: _me?.fullName ?? '',
      authorId: _signedInId,
      createdAt: DateTime.now(),
      audience: Audience.players,
    ),
  );

  @override
  Future<void> setSessionCancelled(
    String sessionId, {
    required bool cancelled,
    String? reason,
  }) async {
    final i = _data.sessions.indexWhere((s) => s.id == sessionId);
    final s = _data.sessions[i];
    _data.sessions[i] = TrainingSession(
      id: s.id,
      start: s.start,
      end: s.end,
      place: s.place,
      focus: s.focus,
      coachNote: s.coachNote,
      cancelled: cancelled,
      cancelReason: cancelled ? reason : null,
      templateId: s.templateId,
      originalStart: s.originalStart,
      moved: s.moved,
      planPublished: s.planPublished,
    );
    if (cancelled && !s.cancelled) {
      _announce(
        'Ακύρωση προπόνησης',
        'Η προπόνηση της ${_label(s.start)} ακυρώθηκε.'
            '${(reason ?? '').trim().isEmpty ? '' : ' Αιτία: ${reason!.trim()}'}',
      );
    }
  }

  String _label(DateTime d) {
    const days = [
      'Δευτέρα',
      'Τρίτη',
      'Τετάρτη',
      'Πέμπτη',
      'Παρασκευή',
      'Σάββατο',
      'Κυριακή',
    ];
    String two(int n) => n.toString().padLeft(2, '0');
    return '${days[d.weekday - 1]} ${two(d.day)}/${two(d.month)} '
        '${two(d.hour)}:${two(d.minute)}';
  }

  // ---- Matches ----

  @override
  Future<List<FootballMatch>> fetchMatches() async =>
      List.unmodifiable(_data.matches);

  @override
  Future<List<StandingRow>> fetchStandings() async => List.unmodifiable(
    [..._data.standings]..sort((a, b) => a.position.compareTo(b.position)),
  );

  final _matchAttendance = <MatchAttendance>[];

  /// A few answers for the upcoming matches (the signed-in member has none).
  void _seedMatchAttendance(DateTime now) {
    final players = _data.members
        .where((m) => countsInAttendance(m) && m.id != MockData.currentUserId)
        .toList();
    for (final match in _data.matches.where((m) => m.kickoff.isAfter(now))) {
      for (var i = 0; i < players.length; i++) {
        if (i % 3 == 2) continue; // no answer yet
        _matchAttendance.add(
          MatchAttendance(
            matchId: match.id,
            memberId: players[i].id,
            response: i % 5 == 4 ? RsvpResponse.no : RsvpResponse.yes,
          ),
        );
      }
    }
  }

  @override
  Future<List<MatchAttendance>> fetchMatchAttendance() async =>
      List.unmodifiable(_matchAttendance);

  @override
  Future<void> setMatchResponse({
    required String matchId,
    required String memberId,
    required RsvpResponse response,
  }) async {
    // Same rule as the database trigger (0013).
    final match = _data.matches.where((m) => m.id == matchId).firstOrNull;
    if (!_isManager &&
        match != null &&
        _settings.isMatchLocked(match.kickoff)) {
      throw const AppFailure(
        'Οι απαντήσεις για αυτόν τον αγώνα έκλεισαν. Επικοινώνησε με τον προπονητή.',
        code: 'match_rsvp_locked',
      );
    }
    _matchAttendance.removeWhere(
      (a) => a.matchId == matchId && a.memberId == memberId,
    );
    _matchAttendance.add(
      MatchAttendance(
        matchId: matchId,
        memberId: memberId,
        response: response == RsvpResponse.late ? RsvpResponse.yes : response,
      ),
    );
  }

  @override
  Future<List<SquadCall>> fetchSquadCalls() async =>
      List.unmodifiable(_data.squadCalls);

  @override
  Future<List<CardRecord>> fetchCards() async => List.unmodifiable(_data.cards);

  @override
  Future<CardRecord> addCard(CardRecord draft) async {
    final card = draft.withId(_id('k'));
    _data.cards.insert(0, card);
    return card;
  }

  @override
  Future<void> updateCard(CardRecord card) async {
    final i = _data.cards.indexWhere((c) => c.id == card.id);
    _data.cards[i] = card;
  }

  @override
  Future<void> deleteCard(String cardId) async =>
      _data.cards.removeWhere((c) => c.id == cardId);

  @override
  Future<List<Team>> fetchTeams() async => List.unmodifiable(
    [..._data.teams]..sort((a, b) => a.name.compareTo(b.name)),
  );

  @override
  Future<void> saveTeam(Team team) async {
    final i = _data.teams.indexWhere((t) => t.id == team.id);
    if (team.id.isEmpty || i == -1) {
      _data.teams.add(
        Team(
          id: _id('team'),
          name: team.name,
          shortName: team.shortName,
          crestUrl: team.crestUrl,
        ),
      );
    } else {
      _data.teams[i] = team;
    }
  }

  @override
  Future<void> deleteTeam(String teamId) async {
    if (_data.matches.any((m) => m.opponentId == teamId)) {
      throw const AppFailure(
        'Η ομάδα έχει αγώνες. Διάγραψε πρώτα τους αγώνες της.',
        code: 'team_in_use',
      );
    }
    _data.teams.removeWhere((t) => t.id == teamId && !t.isUs);
  }

  /// No storage in mock mode: the image travels inside a data: URL.
  @override
  Future<String> uploadTeamCrest(List<int> bytes, String fileName) async =>
      Uri.dataFromBytes(bytes, mimeType: _imageMime(fileName)).toString();

  static String _imageMime(String fileName) =>
      switch (fileName.toLowerCase().split('.').last) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'svg' => 'image/svg+xml',
        _ => 'image/jpeg',
      };

  FootballMatch _matchFrom(MatchInput input, String id, {FootballMatch? old}) =>
      FootballMatch(
        id: id,
        competition: input.competition,
        roundLabel: input.roundLabel,
        isHome: input.isHome,
        opponent: _data.teams.firstWhere((t) => t.id == input.opponentId).name,
        opponentId: input.opponentId,
        kickoff: input.kickoff,
        venue: input.venue ?? '',
        meetTime: input.meetTime,
        ourScore: old?.ourScore,
        theirScore: old?.theirScore,
        season: input.season,
        squadPublished: old?.squadPublished ?? false,
        cupPhase: input.competition == Competition.cup
            ? (input.cupPhase ?? CupPhase.phaseA)
            : null,
      );

  int _matchIndex(String id) => _data.matches.indexWhere((m) => m.id == id);

  @override
  Future<String> saveMatch(MatchInput input, {String? id}) async {
    if (id == null) {
      final match = _matchFrom(input, _id('match'));
      _data.matches.add(match);
      return match.id;
    }
    final i = _matchIndex(id);
    _data.matches[i] = _matchFrom(input, id, old: _data.matches[i]);
    return id;
  }

  @override
  Future<void> deleteMatch(String matchId) async {
    _data.matches.removeWhere((m) => m.id == matchId);
    _data.squadCalls.removeWhere((c) => c.matchId == matchId);
    _data.cards.removeWhere((c) => c.matchId == matchId);
    _data.matchEvents.removeWhere((e) => e.matchId == matchId);
  }

  @override
  Future<void> setScore(
    String matchId, {
    int? ourScore,
    int? theirScore,
  }) async {
    final i = _matchIndex(matchId);
    _data.matches[i] = _data.matches[i].withScore(ourScore, theirScore);
  }

  SquadCall _call(String matchId) => _data.squadCalls.firstWhere(
    (c) => c.matchId == matchId,
    orElse: () => SquadCall(matchId: matchId, memberIds: const {}),
  );

  void _putCall(SquadCall call) {
    _data.squadCalls
      ..removeWhere((c) => c.matchId == call.matchId)
      ..add(call);
  }

  @override
  Future<void> setSquad(String matchId, Set<String> memberIds) async =>
      _putCall(_call(matchId).copyWith(memberIds: {...memberIds}));

  @override
  Future<void> setSquadPublished(
    String matchId, {
    required bool published,
  }) async {
    _putCall(_call(matchId).copyWith(published: published));
    final i = _matchIndex(matchId);
    _data.matches[i] = _data.matches[i].withSquadPublished(published);
  }

  @override
  Future<void> saveLineup(String matchId, LineupInput lineup) async {
    if (lineup.starters.length > 11) {
      throw const AppFailure('Η αρχική ενδεκάδα έχει το πολύ 11 παίκτες');
    }
    _putCall(
      _call(matchId).copyWith(
        memberIds: {...lineup.starters.keys, ...lineup.substitutes},
        formation: () => lineup.formation,
        lineup: {...lineup.starters},
      ),
    );
  }

  @override
  Future<void> setPlayed(
    String matchId,
    String memberId, {
    required bool played,
  }) async {
    final old = _call(matchId);
    _putCall(
      old.copyWith(
        playedIds: played
            ? {...old.playedIds, memberId}
            : ({...old.playedIds}..remove(memberId)),
      ),
    );
  }

  @override
  Future<List<MatchEvent>> fetchMatchEvents() async =>
      List.unmodifiable(_data.matchEvents);

  @override
  Future<void> addMatchEvent(MatchEvent draft) async => _data.matchEvents.add(
    MatchEvent(
      id: _id('ev'),
      matchId: draft.matchId,
      memberId: draft.memberId,
      type: draft.type,
      minute: draft.minute,
    ),
  );

  @override
  Future<void> deleteMatchEvent(String eventId) async =>
      _data.matchEvents.removeWhere((e) => e.id == eventId);

  @override
  Future<void> saveStanding(StandingRow row, {required String season}) async {
    final team = _data.teams.firstWhere((t) => t.id == row.teamId);
    final saved = row.copyWith(
      id: row.id.isEmpty ? _id('st') : row.id,
      team: team.name,
      isUs: team.isUs,
    );
    final i = _data.standings.indexWhere((s) => s.id == row.id);
    if (row.id.isEmpty || i == -1) {
      _data.standings.add(saved);
    } else {
      _data.standings[i] = saved;
    }
  }

  @override
  Future<void> deleteStanding(String standingId) async =>
      _data.standings.removeWhere((s) => s.id == standingId);

  // ---- League counting ----

  @override
  Future<LeagueBaseline?> fetchLeagueBaseline({required String season}) async {
    final day = _data.leagueBaselines[season];
    return day == null
        ? null
        : LeagueBaseline(season: season, countedUntil: day);
  }

  @override
  Future<void> setLeagueBaseline(
    DateTime? countedUntil, {
    required String season,
  }) async => countedUntil == null
      ? _data.leagueBaselines.remove(season)
      : _data.leagueBaselines[season] = DateTime(
          countedUntil.year,
          countedUntil.month,
          countedUntil.day,
        );

  @override
  Future<List<LeagueResult>> fetchLeagueResults() async =>
      List.unmodifiable(_data.leagueResults);

  @override
  Future<void> saveLeagueResult(LeagueResultInput input, {String? id}) async {
    String name(String teamId) =>
        _data.teams.firstWhere((t) => t.id == teamId).name;
    final result = LeagueResult(
      id: id ?? _id('lr'),
      season: input.season,
      roundLabel: input.roundLabel,
      homeTeamId: input.homeTeamId,
      homeTeam: name(input.homeTeamId),
      awayTeamId: input.awayTeamId,
      awayTeam: name(input.awayTeamId),
      kickoff: input.kickoff,
      homeScore: input.homeScore,
      awayScore: input.awayScore,
    );
    final i = _data.leagueResults.indexWhere((r) => r.id == id);
    if (i == -1) {
      _data.leagueResults.add(result);
    } else {
      _data.leagueResults[i] = result;
    }
  }

  @override
  Future<void> deleteLeagueResult(String id) async =>
      _data.leagueResults.removeWhere((r) => r.id == id);

  // ---- Cup ----

  @override
  Future<List<CupResult>> fetchCupResults() async =>
      List.unmodifiable(_data.cupResults);

  @override
  Future<void> saveCupResult(CupResultInput input, {String? id}) async {
    String name(String teamId) =>
        _data.teams.firstWhere((t) => t.id == teamId).name;
    final result = CupResult(
      id: id ?? _id('cr'),
      season: input.season,
      phase: input.phase,
      roundLabel: input.roundLabel,
      homeTeamId: input.homeTeamId,
      homeTeam: name(input.homeTeamId),
      awayTeamId: input.awayTeamId,
      awayTeam: name(input.awayTeamId),
      kickoff: input.kickoff,
      homeScore: input.homeScore,
      awayScore: input.awayScore,
    );
    final i = _data.cupResults.indexWhere((r) => r.id == id);
    if (i == -1) {
      _data.cupResults.add(result);
    } else {
      _data.cupResults[i] = result;
    }
  }

  @override
  Future<void> deleteCupResult(String id) async =>
      _data.cupResults.removeWhere((r) => r.id == id);

  @override
  Future<Team?> fetchFinalFourSeed({required String season}) async {
    final id = _data.finalFourSeeds[season];
    for (final t in _data.teams) {
      if (t.id == id) return t;
    }
    return null;
  }

  @override
  Future<void> setFinalFourSeed(
    String? teamId, {
    required String season,
  }) async => teamId == null
      ? _data.finalFourSeeds.remove(season)
      : _data.finalFourSeeds[season] = teamId;

  // ---- Rules ----

  @override
  Future<List<RuleSection>> fetchSections() async => List.unmodifiable(
    [..._data.ruleSections]..sort((a, b) => a.order.compareTo(b.order)),
  );

  @override
  Future<RulesVersion?> fetchCurrentVersion() async => _data.rulesVersion;

  @override
  Future<RuleAcceptance?> fetchAcceptance({
    required String memberId,
    required String versionId,
  }) async {
    final acceptance = _acceptances[memberId];
    return acceptance?.versionId == versionId ? acceptance : null;
  }

  @override
  Future<RuleAcceptance> accept({
    required String memberId,
    required String versionId,
  }) async {
    final acceptance = RuleAcceptance(
      memberId: memberId,
      versionId: versionId,
      acceptedAt: DateTime.now(),
    );
    _acceptances[memberId] = acceptance;
    return acceptance;
  }

  void _ensureVersion() {
    _data.rulesVersion ??= RulesVersion(
      id: _id('rv'),
      version: '1.0',
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> saveSection(RuleSection section) async {
    _ensureVersion();
    final i = _data.ruleSections.indexWhere((s) => s.id == section.id);
    if (section.id.isEmpty || i == -1) {
      final next = _data.ruleSections.fold<int>(
        0,
        (max, s) => s.order > max ? s.order : max,
      );
      _data.ruleSections.add(
        RuleSection(
          id: _id('rs'),
          order: next + 1,
          title: section.title,
          body: section.body,
        ),
      );
    } else {
      _data.ruleSections[i] = section;
    }
  }

  @override
  Future<void> deleteSection(String sectionId) async =>
      _data.ruleSections.removeWhere((s) => s.id == sectionId);

  @override
  Future<void> reorderSections(List<String> sectionIds) async {
    final byId = {for (final s in _data.ruleSections) s.id: s};
    _data.ruleSections
      ..clear()
      ..addAll([
        for (var i = 0; i < sectionIds.length; i++)
          RuleSection(
            id: sectionIds[i],
            order: i + 1,
            title: byId[sectionIds[i]]!.title,
            body: byId[sectionIds[i]]!.body,
          ),
      ]);
  }

  @override
  Future<void> publishNewVersion(String versionLabel) async {
    _data.rulesVersion = RulesVersion(
      id: _id('rv'),
      version: versionLabel,
      updatedAt: DateTime.now(),
    );
  }

  // ---- Announcements & settings ----

  @override
  Future<List<Announcement>> fetchAnnouncements() async {
    final list = [..._data.announcements]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(list);
  }

  @override
  Future<void> createAnnouncement({
    required String title,
    required String body,
    required Audience audience,
  }) async {
    _data.announcements.add(
      Announcement(
        id: _id('a'),
        title: title,
        body: body,
        author: _me?.fullName ?? '',
        authorId: _signedInId,
        createdAt: DateTime.now(),
        audience: audience,
      ),
    );
  }

  @override
  Future<void> deleteAnnouncement(String announcementId) async =>
      _data.announcements.removeWhere((a) => a.id == announcementId);

  @override
  Future<ClubSettings> fetchSettings() async => _settings;

  @override
  Future<void> setMyAppColor(String? hex) async {}

  @override
  Future<void> saveSettings(ClubSettings settings) async =>
      _settings = settings;

  // ===========================================================================
  // Planning (0006)
  // ===========================================================================

  final _templates = <TrainingTemplate>[];
  final _exercises = <Exercise>[];
  final _plans = <SessionExercise>[];
  final _skips = <String>{};
  final _imageUrls = <String, String>{};

  void _seedPlanning(DateTime now) {
    _exercises.addAll(const [
      Exercise(
        id: 'ex1',
        name: 'Δυναμικό ζέσταμα με μπάλα',
        category: ExerciseCategory.warmup,
        description: 'Τζόκινγκ σε ζεύγη με πάσες και σύντομα σπριντ.',
        purpose: 'Ανεβάζει θερμοκρασία και παλμούς.',
        benefits: 'Λιγότεροι τραυματισμοί.',
        durationMin: 12,
        minPlayers: 2,
        intensity: ExerciseIntensity.low,
      ),
      Exercise(
        id: 'ex2',
        name: 'Rondo 5 εναντίον 2',
        category: ExerciseCategory.technique,
        description: 'Πέντε κρατούν την μπάλα, δύο πιέζουν.',
        purpose: 'Γρήγορη κυκλοφορία.',
        benefits: 'Πάσα υπό πίεση.',
        durationMin: 15,
        minPlayers: 7,
        maxPlayers: 14,
        mediaType: ExerciseMedia.youtube,
        youtubeUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      ),
      Exercise(
        id: 'ex3',
        name: 'Παιχνίδι κατοχής 8 εναντίον 8',
        category: ExerciseCategory.tactics,
        description: 'Κατοχή σε γήπεδο 40×30, 10 πάσες = πόντος.',
        purpose: 'Κράτημα μπάλας και πίεση μετά την απώλεια.',
        benefits: 'Οργάνωση στην κατοχή.',
        durationMin: 20,
        minPlayers: 16,
        maxPlayers: 18,
        intensity: ExerciseIntensity.high,
      ),
      Exercise(
        id: 'ex4',
        name: 'Παιχνίδι κατοχής σε μικρό χώρο',
        category: ExerciseCategory.tactics,
        description: 'Κατοχή σε χώρο 25×20 με ομάδες των 2–6 παικτών.',
        purpose: 'Κράτημα μπάλας σε μικρούς χώρους.',
        benefits: 'Γρήγορες αποφάσεις.',
        durationMin: 15,
        minPlayers: 4,
        maxPlayers: 12,
        intensity: ExerciseIntensity.high,
      ),
      Exercise(
        id: 'ex5',
        name: 'Αποθεραπεία και διατάσεις',
        category: ExerciseCategory.cooldown,
        description: 'Ήπιο τρέξιμο και στατικές διατάσεις.',
        purpose: 'Ομαλή επαναφορά.',
        benefits: 'Λιγότεροι πόνοι την επόμενη μέρα.',
        durationMin: 10,
        intensity: ExerciseIntensity.low,
      ),
    ]);
    // A published plan for the next session, so players see something.
    final upcoming = _data.sessions.where((s) => s.end.isAfter(now)).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    if (upcoming.isNotEmpty) {
      final next = upcoming.first;
      final i = _data.sessions.indexWhere((s) => s.id == next.id);
      _data.sessions[i] = next.copyWith(planPublished: true);
      _plans.addAll([
        SessionExercise(
          id: 'pl1',
          sessionId: next.id,
          exerciseId: 'ex1',
          sortOrder: 1,
        ),
        SessionExercise(
          id: 'pl2',
          sessionId: next.id,
          exerciseId: 'ex3',
          sortOrder: 2,
        ),
        SessionExercise(
          id: 'pl3',
          sessionId: next.id,
          exerciseId: 'ex5',
          sortOrder: 3,
        ),
      ]);
    }
  }

  @override
  Future<List<TrainingTemplate>> fetchTemplates() async => List.unmodifiable(
    [..._templates]..sort(
      (a, b) => a.weekday != b.weekday
          ? a.weekday.compareTo(b.weekday)
          : a.startMinutes.compareTo(b.startMinutes),
    ),
  );

  @override
  Future<void> saveTemplate(TrainingTemplate template) async {
    final i = _templates.indexWhere((t) => t.id == template.id);
    if (template.id.isEmpty || i == -1) {
      _templates.add(
        TrainingTemplate(
          id: _id('tpl'),
          weekday: template.weekday,
          startMinutes: template.startMinutes,
          endMinutes: template.endMinutes,
          place: template.place,
          defaultFocus: template.defaultFocus,
          validFrom: template.validFrom,
          validTo: template.validTo,
          active: template.active,
        ),
      );
    } else {
      _templates[i] = template;
    }
  }

  @override
  Future<void> deleteTemplate(String templateId) async =>
      _templates.removeWhere((t) => t.id == templateId);

  @override
  Future<int> generateSessions(DateTime from, DateTime to) async {
    var created = 0;
    for (
      var d = DateTime(from.year, from.month, from.day);
      !d.isAfter(to);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      for (final t in _templates.where((t) => t.active)) {
        if (d.weekday != t.weekday) continue;
        if (d.isBefore(DateUtilsLite.dateOnly(t.validFrom))) continue;
        if (t.validTo != null && d.isAfter(t.validTo!)) continue;
        final key = '${t.id}|${d.toIso8601String()}';
        if (_skips.contains(key)) continue;
        final exists = _data.sessions.any(
          (s) =>
              s.templateId == t.id &&
              DateUtilsLite.dateOnly(s.originalStart ?? s.start) == d,
        );
        if (exists) continue;
        _data.sessions.add(
          TrainingSession(
            id: _id('t'),
            start: d.add(Duration(minutes: t.startMinutes)),
            end: d.add(Duration(minutes: t.endMinutes)),
            place: t.place,
            focus: t.defaultFocus ?? '',
            templateId: t.id,
          ),
        );
        created++;
      }
    }
    return created;
  }

  @override
  Future<void> moveSession(
    String sessionId,
    DateTime start,
    DateTime end,
  ) async {
    final i = _data.sessions.indexWhere((s) => s.id == sessionId);
    final old = _data.sessions[i];
    _data.sessions[i] = _moved(old, start, end);
    if (start != old.start) {
      _announce(
        'Αλλαγή προπόνησης',
        'Η προπόνηση της ${_label(old.start)} μεταφέρθηκε στις ${_label(start)}.',
      );
    }
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    final s = _data.sessions.firstWhere((s) => s.id == sessionId);
    if (s.templateId != null) {
      _skips.add(
        '${s.templateId}|${DateUtilsLite.dateOnly(s.originalStart ?? s.start).toIso8601String()}',
      );
    }
    _data.sessions.removeWhere((s) => s.id == sessionId);
    _data.attendance.removeWhere((a) => a.sessionId == sessionId);
    _plans.removeWhere((p) => p.sessionId == sessionId);
  }

  final _planAnnounced = <String>{};

  @override
  Future<void> setPlanPublished(
    String sessionId, {
    required bool published,
  }) async {
    final i = _data.sessions.indexWhere((s) => s.id == sessionId);
    final s = _data.sessions[i];
    _data.sessions[i] = s.copyWith(planPublished: published);
    // Like the database: announced once, for future sessions.
    if (published &&
        !s.planPublished &&
        s.start.isAfter(DateTime.now()) &&
        _planAnnounced.add(sessionId)) {
      _announce(
        'Το πλάνο της προπόνησης',
        'Δημοσιεύτηκε το πλάνο για την προπόνηση της ${_label(s.start)}. '
            'Δες το στις Προπονήσεις.',
      );
    }
  }

  @override
  Future<List<Exercise>> fetchExercises() async => List.unmodifiable(
    [..._exercises]..sort((a, b) => a.name.compareTo(b.name)),
  );

  @override
  Future<String> saveExercise(Exercise exercise) async {
    final i = _exercises.indexWhere((e) => e.id == exercise.id);
    if (exercise.id.isEmpty || i == -1) {
      final id = _id('ex');
      _exercises.add(
        Exercise(
          id: id,
          name: exercise.name,
          category: exercise.category,
          description: exercise.description,
          purpose: exercise.purpose,
          benefits: exercise.benefits,
          durationMin: exercise.durationMin,
          minPlayers: exercise.minPlayers,
          maxPlayers: exercise.maxPlayers,
          intensity: exercise.intensity,
          equipment: exercise.equipment,
          mediaType: exercise.mediaType,
          youtubeUrl: exercise.youtubeUrl,
          imagePath: exercise.imagePath,
        ),
      );
      return id;
    }
    _exercises[i] = exercise;
    return exercise.id;
  }

  @override
  Future<bool> deleteOrArchiveExercise(String exerciseId) async {
    if (_plans.any((p) => p.exerciseId == exerciseId)) {
      await setExerciseArchived(exerciseId, archived: true);
      return true;
    }
    _exercises.removeWhere((e) => e.id == exerciseId);
    return false;
  }

  @override
  Future<void> setExerciseArchived(
    String exerciseId, {
    required bool archived,
  }) async {
    final i = _exercises.indexWhere((e) => e.id == exerciseId);
    _exercises[i] = _exercises[i].copyWith(archived: archived);
  }

  @override
  Future<String> uploadExerciseImage(List<int> bytes, String fileName) async {
    final path = 'exercises/${_id('img')}-$fileName';
    _imageUrls[path] = 'mock://$path';
    return path;
  }

  @override
  Future<Map<String, String>> exerciseImageUrls(List<String> paths) async => {
    for (final p in paths)
      if (_imageUrls[p] != null) p: _imageUrls[p]!,
  };

  @override
  Future<List<SessionExercise>> fetchSessionPlan(String sessionId) async {
    final session = _data.sessions.where((s) => s.id == sessionId).firstOrNull;
    final me = _me;
    final manager =
        me != null &&
        (me.permissionLevel == PermissionLevel.admin ||
            me.permissionLevel == PermissionLevel.coach);
    if (session == null || (!session.planPublished && !manager)) {
      return const [];
    }
    return List.unmodifiable(
      _plans.where((p) => p.sessionId == sessionId).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
    );
  }

  @override
  Future<void> saveSessionPlan(
    String sessionId,
    List<SessionExercise> items,
  ) async {
    _plans.removeWhere((p) => p.sessionId == sessionId);
    for (var i = 0; i < items.length; i++) {
      _plans.add(
        SessionExercise(
          id: _id('pl'),
          sessionId: sessionId,
          exerciseId: items[i].exerciseId,
          sortOrder: i + 1,
          durationMin: items[i].durationMin,
          notes: items[i].notes,
        ),
      );
    }
  }

  @override
  Future<List<PlayerStats>> fetchPlayerStats({String? memberId}) async {
    final me = _me;
    final manager =
        me != null &&
        (me.permissionLevel == PermissionLevel.admin ||
            me.permissionLevel == PermissionLevel.coach);
    final target = manager ? memberId : _signedInId;
    final now = DateTime.now();
    final past =
        _data.sessions
            .where((s) => !s.cancelled && s.end.isBefore(now))
            .toList()
          ..sort((a, b) => b.start.compareTo(a.start));
    final last4From = now.subtract(const Duration(days: 28));
    final players = _data.members.where(
      (m) =>
          m.active &&
          countsInAttendance(m) &&
          (target == null || m.id == target),
    );
    return [for (final m in players) _statsFor(m, past, last4From)]
      ..sort((a, b) => a.fullName.compareTo(b.fullName));
  }

  PlayerStats _statsFor(
    Member m,
    List<TrainingSession> pastNewestFirst,
    DateTime last4From,
  ) {
    Attendance? rowFor(TrainingSession s) => _data.attendance
        .where((a) => a.sessionId == s.id && a.memberId == m.id)
        .firstOrNull;
    var attended = 0, last4 = 0, last4Attended = 0, answered = 0, noShows = 0;
    var streak = 0;
    var streakOpen = true;
    DateTime? lastAbsence;
    for (final s in pastNewestFirst) {
      final a = rowFor(s);
      final present = a?.present == true;
      if (present) attended++;
      if (s.start.isAfter(last4From)) {
        last4++;
        if (present) last4Attended++;
      }
      if (a != null && a.response != RsvpResponse.none) answered++;
      if ((a?.response.isComing ?? false) && a?.present == false) noShows++;
      if (a?.present == false) lastAbsence ??= s.start;
      if (streakOpen && present) {
        streak++;
      } else {
        streakOpen = false;
      }
    }
    double? pct(int part, int total) =>
        total == 0 ? null : (1000 * part / total).round() / 10;
    return PlayerStats(
      memberId: m.id,
      fullName: m.fullName,
      shirtNumber: m.shirtNumber,
      sessionsTotal: pastNewestFirst.length,
      attended: attended,
      attendancePct: pct(attended, pastNewestFirst.length),
      last4Total: last4,
      last4Attended: last4Attended,
      last4Pct: pct(last4Attended, last4),
      currentStreak: streak,
      lastAbsence: lastAbsence,
      answered: answered,
      responseRate: pct(answered, pastNewestFirst.length),
      noShows: noShows,
      matchesPlayed: m.matchesPlayed,
    );
  }

  @override
  Future<List<SessionAttendanceStat>> fetchTeamSessionStats() async {
    final me = _me;
    if (me == null ||
        (me.permissionLevel != PermissionLevel.admin &&
            me.permissionLevel != PermissionLevel.coach)) {
      throw const AppFailure('Δεν έχεις δικαίωμα για αυτή την ενέργεια.');
    }
    final now = DateTime.now();
    final counted = _data.members
        .where((m) => m.active && countsInAttendance(m))
        .map((m) => m.id)
        .toSet();
    final past =
        _data.sessions
            .where((s) => !s.cancelled && s.end.isBefore(now))
            .toList()
          ..sort((a, b) => a.start.compareTo(b.start));
    return [
      for (final s in past)
        () {
          final present = _data.attendance
              .where(
                (a) =>
                    a.sessionId == s.id &&
                    a.present == true &&
                    counted.contains(a.memberId),
              )
              .length;
          return SessionAttendanceStat(
            sessionId: s.id,
            startsAt: s.start,
            weekday: s.start.weekday,
            present: present,
            expected: counted.length,
            pct: counted.isEmpty
                ? null
                : (1000 * present / counted.length).round() / 10,
          );
        }(),
    ];
  }

  @override
  Future<TeamAverage> fetchTeamAverage() async {
    final stats = await fetchPlayerStatsAll();
    double? mean(Iterable<double?> v) {
      final xs = v.whereType<double>().toList();
      return xs.isEmpty
          ? null
          : (10 * xs.reduce((a, b) => a + b) / xs.length).round() / 10;
    }

    return TeamAverage(
      seasonPct: mean(stats.map((s) => s.attendancePct)),
      last4Pct: mean(stats.map((s) => s.last4Pct)),
    );
  }

  /// Everyone's statistics, regardless of who is signed in (for averages).
  Future<List<PlayerStats>> fetchPlayerStatsAll() async {
    final now = DateTime.now();
    final past =
        _data.sessions
            .where((s) => !s.cancelled && s.end.isBefore(now))
            .toList()
          ..sort((a, b) => b.start.compareTo(a.start));
    final last4From = now.subtract(const Duration(days: 28));
    return [
      for (final m in _data.members.where(
        (m) => m.active && countsInAttendance(m),
      ))
        _statsFor(m, past, last4From),
    ];
  }

  @override
  Future<List<String>> fetchSessionIdsUsingExercise(String exerciseId) async {
    final visible = _data.sessions
        .where((s) => _isManager || s.planPublished)
        .map((s) => s.id)
        .toSet();
    return [
      for (final p in _plans)
        if (p.exerciseId == exerciseId && visible.contains(p.sessionId))
          p.sessionId,
    ];
  }

  // ---- Equipment (migration 0011) ----

  @override
  Future<List<EquipmentItem>> fetchEquipmentItems() async =>
      List.unmodifiable(_data.equipmentItems);

  @override
  Future<void> saveEquipmentItem(EquipmentItem item) async {
    if (item.id.isEmpty) {
      _data.equipmentItems.add(
        EquipmentItem(
          id: _id('eq'),
          name: item.name,
          description: item.description,
        ),
      );
      return;
    }
    final i = _data.equipmentItems.indexWhere((e) => e.id == item.id);
    _data.equipmentItems[i] = item;
    // Hand-outs show the item's current name.
    for (var j = 0; j < _data.equipmentIssues.length; j++) {
      final e = _data.equipmentIssues[j];
      if (e.itemId == item.id) {
        _data.equipmentIssues[j] = _issueWith(e, itemName: item.name);
      }
    }
  }

  @override
  Future<bool> deleteOrArchiveEquipmentItem(String itemId) async {
    if (_data.equipmentIssues.any((e) => e.itemId == itemId)) {
      await setEquipmentItemArchived(itemId, archived: true);
      return true;
    }
    _data.equipmentItems.removeWhere((e) => e.id == itemId);
    return false;
  }

  @override
  Future<void> setEquipmentItemArchived(
    String itemId, {
    required bool archived,
  }) async {
    final i = _data.equipmentItems.indexWhere((e) => e.id == itemId);
    final old = _data.equipmentItems[i];
    _data.equipmentItems[i] = EquipmentItem(
      id: old.id,
      name: old.name,
      description: old.description,
      archived: archived,
    );
  }

  @override
  Future<List<EquipmentIssue>> fetchEquipmentIssues() async =>
      List.unmodifiable(_data.equipmentIssues);

  EquipmentIssue _issueFrom(String id, EquipmentIssueInput input) {
    if (input.quantity < 1) {
      throw const AppFailure('Η ποσότητα πρέπει να είναι τουλάχιστον 1.');
    }
    final item = _data.equipmentItems.firstWhere(
      (e) => e.id == input.itemId,
      orElse: () => throw const AppFailure('Το είδος δεν βρέθηκε.'),
    );
    _member(input.memberId);
    return EquipmentIssue(
      id: id,
      itemId: item.id,
      itemName: item.name,
      memberId: input.memberId,
      quantity: input.quantity,
      size: input.size,
      note: input.note,
      givenOn: DateUtilsLite.dateOnly(input.givenOn),
      returnedOn: input.returnedOn == null
          ? null
          : DateUtilsLite.dateOnly(input.returnedOn!),
    );
  }

  EquipmentIssue _issueWith(
    EquipmentIssue e, {
    String? itemName,
    DateTime? Function()? returnedOn,
  }) => EquipmentIssue(
    id: e.id,
    itemId: e.itemId,
    itemName: itemName ?? e.itemName,
    memberId: e.memberId,
    quantity: e.quantity,
    size: e.size,
    note: e.note,
    givenOn: e.givenOn,
    returnedOn: returnedOn != null ? returnedOn() : e.returnedOn,
  );

  @override
  Future<void> addEquipmentIssues(List<EquipmentIssueInput> inputs) async {
    final created = [for (final input in inputs) _issueFrom(_id('ei'), input)];
    _data.equipmentIssues.addAll(created);
  }

  @override
  Future<void> updateEquipmentIssue(
    String issueId,
    EquipmentIssueInput input,
  ) async {
    final i = _data.equipmentIssues.indexWhere((e) => e.id == issueId);
    _data.equipmentIssues[i] = _issueFrom(issueId, input);
  }

  @override
  Future<void> setEquipmentReturned(
    String issueId,
    DateTime? returnedOn,
  ) async {
    final i = _data.equipmentIssues.indexWhere((e) => e.id == issueId);
    _data.equipmentIssues[i] = _issueWith(
      _data.equipmentIssues[i],
      returnedOn: () =>
          returnedOn == null ? null : DateUtilsLite.dateOnly(returnedOn),
    );
  }

  @override
  Future<void> deleteEquipmentIssue(String issueId) async =>
      _data.equipmentIssues.removeWhere((e) => e.id == issueId);
}

/// DateUtils.dateOnly without importing Flutter into the data layer.
abstract final class DateUtilsLite {
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}
