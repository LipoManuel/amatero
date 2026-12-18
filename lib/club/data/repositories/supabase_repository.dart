import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../models/models.dart';
import '../../core/club_context.dart';
import 'read_only_backend.dart';
import 'repositories.dart';

/// The real backend. Table and column names follow supabase/migrations.
/// Row Level Security decides what each member can read and write; this
/// class only maps rows to the app's models.
class SupabaseRepository implements Backend {
  SupabaseRepository(this._client);

  final sb.SupabaseClient _client;

  sb.GoTrueClient get _auth => _client.auth;

  String? get _userId => _auth.currentUser?.id;

  // ---- Auth ----

  @override
  Future<Member> signIn({
    required String email,
    required String password,
  }) async {
    final sb.AuthResponse response;
    try {
      response = await _auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on sb.AuthException {
      throw const AuthFailure(AuthFailureReason.invalidCredentials);
    }
    // No profile, or active = false.
    final member = await _loadMember(response.user!.id);
    if (member == null) {
      await _auth.signOut();
      throw const AuthFailure(AuthFailureReason.inactive);
    }
    return member;
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    currentClub.value = null;
  }

  @override
  Future<Member?> currentMember() async {
    final id = _userId;
    if (id == null) return null;
    return _loadMember(id);
  }

  @override
  Future<void> sendPasswordReset(String email) => _auth.resetPasswordForEmail(
    email.trim(),
    // On the web the link brings the user back to this site. Mobile deep
    // links need app-link setup (a later step).
    redirectTo: kIsWeb ? '${Uri.base.origin}/club/' : null,
  );

  @override
  Future<void> updatePassword(String password) =>
      _auth.updateUser(sb.UserAttributes(password: password));

  @override
  Stream<AuthChange> get changes => _auth.onAuthStateChange
      .map(
        (state) => switch (state.event) {
          sb.AuthChangeEvent.signedIn => AuthChange.signedIn,
          sb.AuthChangeEvent.signedOut => AuthChange.signedOut,
          sb.AuthChangeEvent.passwordRecovery => AuthChange.passwordRecovery,
          _ => null,
        },
      )
      .where((change) => change != null)
      .cast<AuthChange>();

  Future<Member?> _loadMember(String id) async {
    final row = await _client
        .from('club_members')
        .select()
        .eq('id', id)
        .eq('active', true)
        .maybeSingle();
    if (row == null) return null;
    await _loadClub(row['club_id'] as String, appColor: row['app_color'] as String?);
    final stats = await _client
        .from('club_member_stats')
        .select()
        .eq('profile_id', id)
        .maybeSingle();
    final discipline = await _client
        .from('club_member_discipline')
        .select()
        .eq('profile_id', id)
        .maybeSingle();
    return _member(row, stats, discipline);
  }

  /// The member's Amatero club (clubs is public in Amatero).
  Future<void> _loadClub(String clubId, {String? appColor}) async {
    final loaded = currentClub.value;
    if (loaded?.id == clubId) {
      if (loaded!.appColor != appColor) {
        currentClub.value = loaded.withAppColor(appColor);
      }
      return;
    }
    final club = await _client
        .from('clubs')
        .select('id, name, short_name, union_id, home_ground, colors')
        .eq('id', clubId)
        .single();
    currentClub.value = ClubInfo(
      id: clubId,
      name: club['name'] as String,
      shortName: club['short_name'] as String?,
      unionId: club['union_id'] as String,
      homeGround: club['home_ground'] as String?,
      colors: club['colors'] as String?,
      appColor: appColor,
    );
  }

  Future<ClubInfo> _club() async {
    final club = currentClub.value;
    if (club != null) return club;
    final id = _userId;
    if (id == null) throw const AppFailure('Δεν είστε συνδεδεμένος.');
    final row = await _client
        .from('club_members')
        .select('club_id, app_color')
        .eq('id', id)
        .single();
    await _loadClub(
      row['club_id'] as String,
      appColor: row['app_color'] as String?,
    );
    return currentClub.value!;
  }

  /// Fixtures, opponents and the table come from the union (ΕΠΣ).
  static Never _official() => throw const AppFailure(
    'Οι αγώνες, οι αντίπαλοι και η βαθμολογία ορίζονται από την ΕΠΣ '
    'και ενημερώνονται αυτόματα από το Amatero.',
  );

  // ---- Members ----

  @override
  Future<List<Member>> fetchMembers({bool includeInactive = false}) async {
    var query = _client.from('club_members').select();
    if (!includeInactive) query = query.eq('active', true);
    final rows = await query.order('full_name');
    final stats = _byProfile(await _client.from('club_member_stats').select());
    final discipline = _byProfile(
      await _client.from('club_member_discipline').select(),
    );
    return [
      for (final row in rows)
        _member(row, stats[row['id']], discipline[row['id']]),
    ];
  }

  Map<String, Map<String, dynamic>> _byProfile(
    List<Map<String, dynamic>> rows,
  ) => {for (final r in rows) r['profile_id'] as String: r};

  Member _member(
    Map<String, dynamic> row,
    Map<String, dynamic>? stats,
    Map<String, dynamic>? discipline,
  ) {
    final level = PermissionLevel.values.byName(row['level'] as String);
    return Member(
      id: row['id'] as String,
      fullName: (row['full_name'] as String?) ?? '',
      title: (row['title'] as String?) ?? '',
      permissionLevel: level,
      shirtNumber: row['shirt_number'] as int?,
      position: Position.fromDb(row['position'] as String?),
      phone: row['phone'] as String?,
      email: row['email'] as String?,
      tags: {
        if (level == PermissionLevel.captain) MemberTag.captain,
        if (row['is_injured'] == true) MemberTag.injured,
        if (discipline?['is_suspended'] == true) MemberTag.suspended,
      },
      matchesPlayed: (stats?['matches_played'] as int?) ?? 0,
      goals: (stats?['goals'] as int?) ?? 0,
      assists: (stats?['assists'] as int?) ?? 0,
      active: row['active'] != false,
      mustChangePassword: row['must_change_password'] == true,
      heightCm: row['height_cm'] as int?,
      weightKg: row['weight_kg'] as int?,
      preferredFoot: PreferredFoot.fromDb(row['preferred_foot'] as String?),
      joinedOn: switch (row['joined_on']) {
        final String d => DateTime.tryParse(d),
        _ => null,
      },
      favouritePositions: _positions(row['favourite_positions']),
      alternativePositions: _positions(row['alternative_positions']),
      photoPath: row['photo_path'] as String?,
    );
  }

  /// A text[] of positions; unknown values (and a database without
  /// migration 0008) give an empty list.
  static List<Position> _positions(Object? value) => [
    if (value is List)
      for (final v in value) ?Position.fromDb(v as String?),
  ];

  // ---- Training ----

  @override
  Future<List<TrainingSession>> fetchSessions() async {
    final rows = await _client
        .from('club_training_sessions')
        .select()
        .order('starts_at');
    return [
      for (final r in rows)
        TrainingSession(
          id: r['id'] as String,
          start: _date(r['starts_at']),
          end: _date(r['ends_at']),
          place: r['place'] as String,
          focus: (r['focus'] as String?) ?? '',
          coachNote: r['coach_note'] as String?,
          cancelled: r['cancelled'] == true,
          cancelReason: r['cancel_reason'] as String?,
          templateId: r['template_id'] as String?,
          originalStart: r['original_starts_at'] == null
              ? null
              : _date(r['original_starts_at']),
          moved: r['moved'] == true,
          planPublished: r['plan_published'] == true,
          bringNotes: r['bring_notes'] as String?,
        ),
    ];
  }

  @override
  Future<List<Attendance>> fetchAttendance() async {
    final rows = await _client.from('club_attendance').select();
    return [
      for (final r in rows)
        Attendance(
          sessionId: r['session_id'] as String,
          memberId: r['profile_id'] as String,
          response: switch (r['response']) {
            'yes' => RsvpResponse.yes,
            'no' => RsvpResponse.no,
            'late' => RsvpResponse.late,
            _ => RsvpResponse.none,
          },
          present: r['present'] as bool?,
          lateEta: (r['late_eta'] as String?)?.substring(0, 5),
        ),
    ];
  }

  @override
  Future<Map<String, AttendanceSummary>> fetchAttendanceCounts() async {
    final rows = await _client.rpc<List<dynamic>>('club_attendance_counts');
    return {
      for (final r in rows.cast<Map<String, dynamic>>())
        r['session_id'] as String: AttendanceSummary(
          yes: r['yes_count'] as int,
          no: r['no_count'] as int,
          none: r['no_reply_count'] as int,
          late: (r['late_count'] as int?) ?? 0,
        ),
    };
  }

  @override
  Future<void> setResponse({
    required String sessionId,
    required String memberId,
    required RsvpResponse response,
    String? lateEta,
  }) => _write(
    () => _client.from('club_attendance').upsert({
      'session_id': sessionId,
      'profile_id': memberId,
      'response': response == RsvpResponse.none ? null : response.name,
      // Only sent for "late", so plain answers work before migration 0007.
      if (response == RsvpResponse.late) 'late_eta': lateEta,
    }, onConflict: 'session_id,profile_id'),
  );

  @override
  Future<List<AbsenceNote>> fetchAbsenceNotes() async {
    try {
      final rows = await _client.from('club_attendance_reasons').select();
      return [
        for (final r in rows)
          AbsenceNote(
            sessionId: r['session_id'] as String,
            memberId: r['profile_id'] as String,
            reason: AbsenceReason.values.byName(r['reason'] as String),
            comment: r['comment'] as String?,
          ),
      ];
    } on sb.PostgrestException {
      return const []; // Before migration 0007.
    }
  }

  @override
  Future<void> setAbsenceNote({
    required String sessionId,
    required String memberId,
    AbsenceNote? note,
  }) => _write(() async {
    if (note == null) {
      await _client
          .from('club_attendance_reasons')
          .delete()
          .eq('session_id', sessionId)
          .eq('profile_id', memberId);
      return;
    }
    await _client.from('club_attendance_reasons').upsert({
      'session_id': sessionId,
      'profile_id': memberId,
      'reason': note.reason.name,
      'comment': (note.comment ?? '').trim().isEmpty
          ? null
          : note.comment!.trim(),
    }, onConflict: 'session_id,profile_id');
  });

  // ---- Matches ----

  static const _matchSelect =
      'id, matchday, stage, home_club_id, away_club_id, home_score, '
      'away_score, kickoff, venue, '
      'competition:competitions!inner(kind, name, season:seasons(name)), '
      'home:clubs!matches_home_club_id_fkey(name, home_ground), '
      'away:clubs!matches_away_club_id_fkey(name, home_ground)';

  @override
  Future<List<FootballMatch>> fetchMatches() async {
    final club = await _club();
    final rows = await _client
        .from('matches')
        .select(_matchSelect)
        .or('home_club_id.eq.${club.id},away_club_id.eq.${club.id}')
        .inFilter('competition.kind', ['league', 'cup'])
        .not('kickoff', 'is', null)
        .order('kickoff');
    final info = {
      for (final r in await _client
          .from('club_match_info')
          .select('match_id, meet_time, squad_published'))
        r['match_id'] as String: r,
    };
    return [for (final r in rows) _match(r, club.id, info[r['id']])];
  }

  FootballMatch _match(
    Map<String, dynamic> r,
    String clubId,
    Map<String, dynamic>? info,
  ) {
    final home = r['home'] as Map<String, dynamic>;
    final away = r['away'] as Map<String, dynamic>;
    final competition = r['competition'] as Map<String, dynamic>;
    final isCup = competition['kind'] == 'cup';
    final isHome = r['home_club_id'] == clubId;
    final homeScore = r['home_score'] as int?;
    final awayScore = r['away_score'] as int?;
    final stage = r['stage'] as String?;
    final matchday = r['matchday'] as int?;
    return FootballMatch(
      id: r['id'] as String,
      competition: isCup ? Competition.cup : Competition.league,
      roundLabel: switch (stage) {
        'final' => 'Τελικός',
        'semi' => 'Ημιτελικός',
        _ when isCup => 'Γύρος ${matchday ?? ''}'.trim(),
        _ => 'Αγωνιστική ${matchday ?? ''}'.trim(),
      },
      isHome: isHome,
      opponent: (isHome ? away['name'] : home['name']) as String,
      kickoff: _date(r['kickoff']),
      venue: (r['venue'] as String?) ??
          (home['home_ground'] as String?) ??
          '',
      meetTime: info?['meet_time'] == null ? null : _date(info!['meet_time']),
      ourScore: isHome ? homeScore : awayScore,
      theirScore: isHome ? awayScore : homeScore,
      opponentId: (isHome ? r['away_club_id'] : r['home_club_id']) as String?,
      season:
          ((competition['season'] as Map<String, dynamic>?)?['name']
              as String?) ??
          '',
      squadPublished: info?['squad_published'] == true,
      cupPhase: !isCup
          ? null
          : (stage == 'semi' || stage == 'final')
          ? CupPhase.finalFour
          : CupPhase.phaseA,
    );
  }

  /// The table of the league our club plays in this season, worked out by
  /// Amatero from the official results.
  @override
  Future<List<StandingRow>> fetchStandings() async {
    final club = await _club();
    final comps = await _client
        .from('competition_clubs')
        .select(
          'competition_id, '
          'competition:competitions!inner(kind, season:seasons!inner(is_current))',
        )
        .eq('club_id', club.id)
        .eq('competition.kind', 'league')
        .eq('competition.season.is_current', true)
        .limit(1);
    if (comps.isEmpty) return const [];
    final competitionId = comps.first['competition_id'] as String;
    final played = {
      for (final r in await _client
          .from('standings')
          .select()
          .eq('competition_id', competitionId))
        r['club_id'] as String: r,
    };
    // Clubs without a finished match yet start on zero.
    final rows = [
      for (final r in await _client
          .from('competition_clubs')
          .select('club_id, club:clubs(name)')
          .eq('competition_id', competitionId))
        played[r['club_id']] ??
            {
              'club_id': r['club_id'],
              'club_name': (r['club'] as Map<String, dynamic>)['name'],
              'played': 0,
              'won': 0,
              'drawn': 0,
              'lost': 0,
              'goals_for': 0,
              'goals_against': 0,
              'goal_diff': 0,
              'points': 0,
            },
    ];
    final sorted = [...rows]
      ..sort((a, b) {
        final byPoints = (b['points'] as int).compareTo(a['points'] as int);
        if (byPoints != 0) return byPoints;
        final byDiff = (b['goal_diff'] as int).compareTo(
          a['goal_diff'] as int,
        );
        if (byDiff != 0) return byDiff;
        final byGoals = (b['goals_for'] as int).compareTo(
          a['goals_for'] as int,
        );
        if (byGoals != 0) return byGoals;
        return (a['club_name'] as String).compareTo(b['club_name'] as String);
      });
    return [
      for (final (i, r) in sorted.indexed)
        StandingRow(
          id: r['club_id'] as String,
          teamId: r['club_id'] as String,
          position: i + 1,
          team: r['club_name'] as String,
          played: r['played'] as int,
          won: r['won'] as int,
          drawn: r['drawn'] as int,
          lost: r['lost'] as int,
          goalsFor: r['goals_for'] as int,
          goalsAgainst: r['goals_against'] as int,
          points: r['points'] as int,
          isUs: r['club_id'] == club.id,
        ),
    ];
  }

  @override
  Future<List<MatchAttendance>> fetchMatchAttendance() async {
    try {
      // RLS: own row only, everyone's for admin, coach and captain.
      final rows = await _client
          .from('club_match_attendance')
          .select('match_id, profile_id, response');
      return [
        for (final r in rows)
          MatchAttendance(
            matchId: r['match_id'] as String,
            memberId: r['profile_id'] as String,
            response: switch (r['response']) {
              'yes' => RsvpResponse.yes,
              'no' => RsvpResponse.no,
              _ => RsvpResponse.none,
            },
          ),
      ];
    } on sb.PostgrestException {
      return const []; // Before migration 0013.
    }
  }

  @override
  Future<void> setMatchResponse({
    required String matchId,
    required String memberId,
    required RsvpResponse response,
  }) => _write(
    () => _client.from('club_match_attendance').upsert({
      'match_id': matchId,
      'profile_id': memberId,
      'response': switch (response) {
        RsvpResponse.yes || RsvpResponse.late => 'yes',
        RsvpResponse.no => 'no',
        RsvpResponse.none => null,
      },
    }, onConflict: 'match_id,profile_id'),
  );

  @override
  Future<List<SquadCall>> fetchSquadCalls() async {
    // RLS already hides unpublished squads from players.
    final rows = await _client
        .from('club_squad_calls')
        .select(
          'match_id, profile_id, played, slot, pos_x, pos_y',
        );
    final info = {
      for (final r in await _client
          .from('club_match_info')
          .select('match_id, squad_published, formation'))
        r['match_id'] as String: r,
    };
    final byMatch =
        <
          String,
          ({
            Set<String> ids,
            Set<String> played,
            Map<String, LineupSpot> lineup,
            bool published,
            String? formation,
          })
        >{};
    for (final r in rows) {
      final matchId = r['match_id'] as String;
      final match = info[matchId];
      final entry = byMatch.putIfAbsent(
        matchId,
        () => (
          ids: <String>{},
          played: <String>{},
          lineup: <String, LineupSpot>{},
          published: match?['squad_published'] == true,
          formation: match?['formation'] as String?,
        ),
      );
      final memberId = r['profile_id'] as String;
      entry.ids.add(memberId);
      if (r['played'] == true) entry.played.add(memberId);
      final slot = Position.fromDb(r['slot'] as String?);
      final x = (r['pos_x'] as num?)?.toDouble();
      final y = (r['pos_y'] as num?)?.toDouble();
      if (slot != null && x != null && y != null) {
        entry.lineup[memberId] = LineupSpot(slot: slot, x: x, y: y);
      }
    }
    return [
      for (final e in byMatch.entries)
        SquadCall(
          matchId: e.key,
          memberIds: e.value.ids,
          published: e.value.published,
          playedIds: e.value.played,
          formation: e.value.formation,
          lineup: e.value.lineup,
        ),
    ];
  }

  @override
  Future<List<CardRecord>> fetchCards() async {
    final rows = await _client
        .from('club_cards')
        .select()
        .order('created_at', ascending: false);
    return [for (final r in rows) _card(r)];
  }

  @override
  Future<CardRecord> addCard(CardRecord draft) async {
    final row = await _client
        .from('club_cards')
        .insert({
          'profile_id': draft.memberId,
          'match_id': draft.matchId,
          'minute': draft.minute,
          'type': draft.type.name,
          'reason': draft.reason,
          'note': draft.note,
        })
        .select()
        .single();
    return _card(row);
  }

  CardRecord _card(Map<String, dynamic> r) => CardRecord(
    id: r['id'] as String,
    memberId: r['profile_id'] as String,
    matchId: r['match_id'] as String,
    minute: r['minute'] as int,
    type: CardType.values.byName(r['type'] as String),
    reason: r['reason'] as String,
    note: r['note'] as String?,
  );

  // ---- Rules ----

  @override
  Future<RulesVersion?> fetchCurrentVersion() async {
    final r = await _client
        .from('club_rules_versions')
        .select()
        .eq('is_current', true)
        .maybeSingle();
    if (r == null) return null;
    return RulesVersion(
      id: r['id'] as String,
      version: r['version'] as String,
      updatedAt: _date(r['published_at']),
    );
  }

  @override
  Future<List<RuleSection>> fetchSections() async {
    final current = await fetchCurrentVersion();
    if (current == null) return const [];
    final rows = await _client
        .from('club_rule_sections')
        .select()
        .eq('version_id', current.id)
        .order('sort_order');
    return [
      for (final r in rows)
        RuleSection(
          id: r['id'] as String,
          order: r['sort_order'] as int,
          title: r['title'] as String,
          body: r['body'] as String,
        ),
    ];
  }

  @override
  Future<RuleAcceptance?> fetchAcceptance({
    required String memberId,
    required String versionId,
  }) async {
    final r = await _client
        .from('club_rule_acceptances')
        .select()
        .eq('profile_id', memberId)
        .eq('version_id', versionId)
        .maybeSingle();
    return r == null ? null : _acceptance(r);
  }

  @override
  Future<RuleAcceptance> accept({
    required String memberId,
    required String versionId,
  }) async {
    final r = await _client
        .from('club_rule_acceptances')
        .insert({'profile_id': memberId, 'version_id': versionId})
        .select()
        .single();
    return _acceptance(r);
  }

  RuleAcceptance _acceptance(Map<String, dynamic> r) => RuleAcceptance(
    memberId: r['profile_id'] as String,
    versionId: r['version_id'] as String,
    acceptedAt: _date(r['accepted_at']),
  );

  // ---- Announcements & settings ----

  @override
  Future<List<Announcement>> fetchAnnouncements() async {
    final rows = await _client
        .from('club_announcements')
        .select('*, author:club_members(full_name)')
        .order('created_at', ascending: false);
    return [
      for (final r in rows)
        Announcement(
          id: r['id'] as String,
          title: r['title'] as String,
          body: (r['body'] as String?) ?? '',
          // Seeded announcements have no author; show the club instead.
          author:
              (r['author'] as Map<String, dynamic>?)?['full_name'] as String? ??
              ourClubName(),
          createdAt: _date(r['created_at']),
          audience: Audience.values.byName(r['audience'] as String),
          authorId: r['author_id'] as String?,
        ),
    ];
  }

  @override
  Future<ClubSettings> fetchSettings() async {
    final r = await _client.from('club_settings').select().maybeSingle();
    return ClubSettings(
      yellowsPerSuspension: (r?['yellows_per_suspension'] as int?) ?? 5,
      rsvpLockHours: (r?['rsvp_lock_hours'] as int?) ?? 2,
      lockHoursSupported: r?.containsKey('rsvp_lock_hours') ?? false,
      matchRsvpLockHours: (r?['match_rsvp_lock_hours'] as int?) ?? 3,
    );
  }

  DateTime _date(Object? value) => DateTime.parse(value as String).toLocal();
  // ===========================================================================
  // Writes
  // ===========================================================================

  /// Runs a table write and turns database errors into [AppFailure]s.
  Future<T> _write<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on sb.PostgrestException catch (e) {
      throw postgrestFailure(e.code, e.message, e.details);
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw AppFailure(
        'Δεν ήταν δυνατή η σύνδεση με τη βάση. Έλεγξε το internet και δοκίμασε ξανά.',
        code: 'network',
        details: e.toString(),
      );
    }
  }

  /// Calls the manage-member Edge Function (service role on the server).
  Future<Map<String, dynamic>> _manage(Map<String, Object?> body) async {
    try {
      final response = await _client.functions.invoke(
        'club-manage-member',
        body: body,
      );
      final data = response.data;
      return data is Map ? data.cast<String, dynamic>() : const {};
    } on sb.FunctionException catch (e) {
      final details = e.details;
      final message = details is Map ? details['message'] as String? : null;
      final code = details is Map ? details['error'] as String? : null;
      final technical = 'manage-member HTTP ${e.status}: $details';
      if (e.status == 404 && code == null) throw functionMissing(technical);
      throw AppFailure(
        // Our function answers in Greek; anything else gets a generic text.
        code != null && message != null
            ? message
            : 'Η λειτουργία διαχείρισης απάντησε με σφάλμα (${e.status}).',
        code: code ?? 'function_error',
        details: technical,
      );
    } catch (e) {
      // A missing function has no CORS headers, so the browser blocks the
      // request and we only get a network error.
      throw functionMissing('manage-member: $e');
    }
  }

  // ---- Members ----

  @override
  Future<CreatedMember> createMember(
    MemberInput input, {
    required PermissionLevel caller,
    bool sendInvite = false,
  }) async {
    final data = await _manage({
      'action': 'create',
      'input': input.toJson(caller: caller, creating: true),
      'send_invite': sendInvite,
      'redirect_to': kIsWeb ? '${Uri.base.origin}/club/' : null,
    });
    return CreatedMember(
      memberId: data['member_id'] as String,
      temporaryPassword: data['temporary_password'] as String?,
    );
  }

  @override
  Future<void> updateMember(
    String memberId,
    MemberInput input, {
    required PermissionLevel caller,
  }) async {
    final fields = input.toJson(caller: caller, creating: false);
    // An email change also changes the login, which needs the function.
    final newEmail = fields.remove('email') as String?;
    if (newEmail != null) {
      final current = await _client
          .from('club_members')
          .select('email')
          .eq('id', memberId)
          .maybeSingle();
      final oldEmail = (current?['email'] as String?)?.toLowerCase();
      if (newEmail.trim().toLowerCase() != oldEmail) {
        await _manage({
          'action': 'update',
          'user_id': memberId,
          'input': {...fields, 'email': newEmail},
        });
        return;
      }
    }
    // Everything else is a plain profile update that RLS and the guard
    // trigger allow (admin: all; coach: players' name/number/position/
    // phone/injury). Works even without the Edge Function.
    final updated = await _write(
      () => _client
          .from('club_members')
          .update(fields)
          .eq('id', memberId)
          .select('id'),
    );
    if (updated.isEmpty) {
      throw const AppFailure(
        'Δεν έχεις δικαίωμα να αλλάξεις αυτό το μέλος.',
        code: 'forbidden',
        details: 'profiles update matched 0 rows (RLS)',
      );
    }
  }

  @override
  Future<void> setMemberActive(String memberId, {required bool active}) =>
      _manage({'action': 'set_active', 'user_id': memberId, 'active': active});

  @override
  Future<String> resetMemberPassword(String memberId) async {
    final data = await _manage({
      'action': 'reset_password',
      'user_id': memberId,
    });
    return data['temporary_password'] as String;
  }

  @override
  Future<void> deleteMember(String memberId) =>
      _manage({'action': 'delete', 'user_id': memberId});

  @override
  Future<void> clearMustChangePassword(String memberId) => _write(
    () => _client
        .from('club_members')
        .update({'must_change_password': false})
        .eq('id', memberId),
  );

  // ---- Player profile (migration 0008) ----

  static const _photoBucket = 'club-player-photos';

  @override
  Future<List<PlayerSeasonStats>> fetchPlayerSeasonStats(
    String memberId,
  ) async {
    final rows = await _write(
      () => _client
          .from('club_member_season_stats')
          .select()
          .eq('profile_id', memberId),
    );
    return [
      for (final r in rows)
        PlayerSeasonStats(
          season: r['season'] as String,
          matchesPlayed: (r['matches_played'] as int?) ?? 0,
          goals: (r['goals'] as int?) ?? 0,
          assists: (r['assists'] as int?) ?? 0,
          yellowCards: (r['yellows'] as int?) ?? 0,
          redCards: (r['reds'] as int?) ?? 0,
        ),
    ];
  }

  @override
  Future<void> updatePlayerProfile(String memberId, PlayerProfileInput input) =>
      _updateOwnOrManaged(memberId, input.toJson());

  /// A profile update that RLS and the guard trigger must allow.
  Future<void> _updateOwnOrManaged(
    String memberId,
    Map<String, Object?> fields,
  ) async {
    final updated = await _write(
      () => _client
          .from('club_members')
          .update(fields)
          .eq('id', memberId)
          .select('id'),
    );
    if (updated.isEmpty) {
      throw const AppFailure(
        'Δεν έχεις δικαίωμα να αλλάξεις αυτό το προφίλ.',
        code: 'forbidden',
        details: 'profiles update matched 0 rows (RLS)',
      );
    }
  }

  @override
  Future<String> uploadPlayerPhoto(
    String memberId,
    List<int> bytes,
    String fileName,
  ) async {
    final ext = fileName.toLowerCase().split('.').last;
    final path =
        '$memberId/${DateTime.now().millisecondsSinceEpoch}.'
        '${switch (ext) {
          'png' => 'png',
          'webp' => 'webp',
          _ => 'jpg',
        }}';
    try {
      await _client.storage
          .from(_photoBucket)
          .uploadBinary(
            path,
            Uint8List.fromList(bytes),
            fileOptions: sb.FileOptions(
              contentType: switch (ext) {
                'png' => 'image/png',
                'webp' => 'image/webp',
                _ => 'image/jpeg',
              },
            ),
          );
    } on sb.StorageException catch (e) {
      throw AppFailure(
        'Δεν ανέβηκε η φωτογραφία (${e.statusCode ?? '?'}). '
        'Έλεγξε ότι το μέγεθος είναι έως 5 MB.',
        code: 'upload_failed',
        details: 'storage: ${e.message}',
      );
    }
    final old = await _photoPathOf(memberId);
    await _updateOwnOrManaged(memberId, {'photo_path': path});
    if (old != null && old != path) await _deletePhotoFile(old);
    return path;
  }

  @override
  Future<void> removePlayerPhoto(String memberId) async {
    final old = await _photoPathOf(memberId);
    await _updateOwnOrManaged(memberId, {'photo_path': null});
    if (old != null) await _deletePhotoFile(old);
  }

  Future<String?> _photoPathOf(String memberId) async {
    final row = await _client
        .from('club_members')
        .select('photo_path')
        .eq('id', memberId)
        .maybeSingle();
    return row?['photo_path'] as String?;
  }

  /// Best effort: a leftover file only takes space.
  Future<void> _deletePhotoFile(String path) async {
    try {
      await _client.storage.from(_photoBucket).remove([path]);
    } catch (_) {}
  }

  @override
  Future<String?> playerPhotoUrl(String path) async {
    try {
      return await _client.storage
          .from(_photoBucket)
          .createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }

  // ---- Training ----

  @override
  Future<String> saveSession(TrainingInput input, {String? id}) =>
      _write(() async {
        final row = {
          'starts_at': input.start.toUtc().toIso8601String(),
          'ends_at': input.end.toUtc().toIso8601String(),
          'place': input.place,
          'focus': input.focus,
          'coach_note': input.coachNote,
          if (input.bringNotes != null) 'bring_notes': input.bringNotes,
        };
        if (id != null) {
          await _client.from('club_training_sessions').update(row).eq('id', id);
          return id;
        }
        final created = await _client
            .from('club_training_sessions')
            .insert(row)
            .select('id')
            .single();
        return created['id'] as String;
      });

  @override
  Future<void> setSessionCancelled(
    String sessionId, {
    required bool cancelled,
    String? reason,
  }) => _write(
    // The database tells the players (announcement trigger).
    () => _client
        .from('club_training_sessions')
        .update({
          'cancelled': cancelled,
          // Only sent with a reason, so cancelling still works before
          // migration 0006 adds the column.
          if (cancelled && reason != null && reason.trim().isNotEmpty)
            'cancel_reason': reason.trim(),
        })
        .eq('id', sessionId),
  );

  @override
  Future<void> deleteSession(String sessionId) => _write(
    () => _client.from('club_training_sessions').delete().eq('id', sessionId),
  );

  @override
  Future<void> setPresence({
    required String sessionId,
    required String memberId,
    required bool? present,
  }) => _write(
    () => _client.from('club_attendance').upsert({
      'session_id': sessionId,
      'profile_id': memberId,
      'present': present,
    }, onConflict: 'session_id,profile_id'),
  );

  // ---- Cards ----

  @override
  Future<void> updateCard(CardRecord card) => _write(
    () => _client
        .from('club_cards')
        .update({
          'profile_id': card.memberId,
          'match_id': card.matchId,
          'minute': card.minute,
          'type': card.type.name,
          'reason': card.reason,
          'note': card.note,
        })
        .eq('id', card.id),
  );

  @override
  Future<void> deleteCard(String cardId) =>
      _write(() => _client.from('club_cards').delete().eq('id', cardId));

  // ---- Teams ----
  // Opponents are the clubs of our union in Amatero; the union manages them.

  @override
  Future<List<Team>> fetchTeams() async {
    final club = await _club();
    final rows = await _client
        .from('clubs')
        .select('id, name, short_name')
        .eq('union_id', club.unionId)
        .order('name');
    return [
      for (final r in rows)
        Team(
          id: r['id'] as String,
          name: r['name'] as String,
          shortName: r['short_name'] as String?,
          isUs: r['id'] == club.id,
        ),
    ];
  }

  @override
  Future<void> saveTeam(Team team) async => _official();

  @override
  Future<void> deleteTeam(String teamId) async => _official();

  @override
  Future<String> uploadTeamCrest(List<int> bytes, String fileName) async =>
      _official();

  // ---- Matches ----
  // Fixtures and scores are official (union draw, referee's report). The club
  // only keeps its own match-day details in club_match_info.

  Future<void> _upsertMatchInfo(String matchId, Map<String, dynamic> values) =>
      _write(() async {
        final club = await _club();
        await _client.from('club_match_info').upsert({
          'club_id': club.id,
          'match_id': matchId,
          ...values,
        }, onConflict: 'club_id,match_id');
      });

  @override
  Future<String> saveMatch(MatchInput input, {String? id}) async {
    if (id == null) _official();
    await _upsertMatchInfo(id, {
      'meet_time': input.meetTime?.toUtc().toIso8601String(),
    });
    return id;
  }

  @override
  Future<void> deleteMatch(String matchId) async => _official();

  @override
  Future<void> setScore(String matchId, {int? ourScore, int? theirScore}) async =>
      _official();

  @override
  Future<void> setSquad(String matchId, Set<String> memberIds) =>
      _write(() async {
        final rows = await _client
            .from('club_squad_calls')
            .select('profile_id')
            .eq('match_id', matchId);
        final current = {for (final r in rows) r['profile_id'] as String};
        final removed = current.difference(memberIds).toList();
        final added = memberIds.difference(current);
        if (removed.isNotEmpty) {
          await _client
              .from('club_squad_calls')
              .delete()
              .eq('match_id', matchId)
              .inFilter('profile_id', removed);
        }
        if (added.isNotEmpty) {
          await _client.from('club_squad_calls').insert([
            for (final id in added) {'match_id': matchId, 'profile_id': id},
          ]);
        }
      });

  @override
  Future<void> setSquadPublished(String matchId, {required bool published}) =>
      _upsertMatchInfo(matchId, {'squad_published': published});

  @override
  Future<void> saveLineup(String matchId, LineupInput lineup) => _write(
    () => _client.rpc<void>(
      'club_save_lineup',
      params: {
        'p_match_id': matchId,
        'p_formation': lineup.formation,
        'p_starters': [
          for (final e in lineup.starters.entries)
            {
              'profile_id': e.key,
              'slot': e.value.slot.dbValue,
              'x': e.value.x,
              'y': e.value.y,
            },
        ],
        'p_subs': lineup.substitutes,
      },
    ),
  );

  @override
  Future<void> setPlayed(
    String matchId,
    String memberId, {
    required bool played,
  }) => _write(
    () => _client
        .from('club_squad_calls')
        .update({'played': played})
        .eq('match_id', matchId)
        .eq('profile_id', memberId),
  );

  @override
  Future<List<MatchEvent>> fetchMatchEvents() async {
    final rows = await _client.from('club_match_events').select().order('minute');
    return [
      for (final r in rows)
        MatchEvent(
          id: r['id'] as String,
          matchId: r['match_id'] as String,
          memberId: r['profile_id'] as String,
          type: MatchEventType.values.byName(r['type'] as String),
          minute: r['minute'] as int?,
        ),
    ];
  }

  @override
  Future<void> addMatchEvent(MatchEvent draft) => _write(
    () => _client.from('club_match_events').insert({
      'match_id': draft.matchId,
      'profile_id': draft.memberId,
      'type': draft.type.name,
      'minute': draft.minute,
    }),
  );

  @override
  Future<void> deleteMatchEvent(String eventId) =>
      _write(() => _client.from('club_match_events').delete().eq('id', eventId));

  // ---- Standings, league counting and cup ----
  // Amatero works these out from the official results, so the club app
  // only reads them.

  @override
  Future<void> saveStanding(StandingRow row, {required String season}) async =>
      _official();

  @override
  Future<void> deleteStanding(String standingId) async => _official();

  @override
  Future<LeagueBaseline?> fetchLeagueBaseline({required String season}) async =>
      null;

  @override
  Future<void> setLeagueBaseline(
    DateTime? countedUntil, {
    required String season,
  }) async => _official();

  @override
  Future<List<LeagueResult>> fetchLeagueResults() async => const [];

  @override
  Future<void> saveLeagueResult(LeagueResultInput input, {String? id}) async =>
      _official();

  @override
  Future<void> deleteLeagueResult(String id) async => _official();

  @override
  Future<List<CupResult>> fetchCupResults() async => const [];

  @override
  Future<void> saveCupResult(CupResultInput input, {String? id}) async =>
      _official();

  @override
  Future<void> deleteCupResult(String id) async => _official();

  @override
  Future<Team?> fetchFinalFourSeed({required String season}) async => null;

  @override
  Future<void> setFinalFourSeed(String? teamId, {required String season}) async =>
      _official();

  // ---- Rules ----

  Future<String> _currentVersionId() async {
    final current = await fetchCurrentVersion();
    if (current != null) return current.id;
    final created = await _client
        .from('club_rules_versions')
        .insert({'version': '1.0', 'is_current': true})
        .select('id')
        .single();
    return created['id'] as String;
  }

  @override
  Future<void> saveSection(RuleSection section) => _write(() async {
    if (section.id.isNotEmpty) {
      await _client
          .from('club_rule_sections')
          .update({'title': section.title, 'body': section.body})
          .eq('id', section.id);
      return;
    }
    final versionId = await _currentVersionId();
    final last = await _client
        .from('club_rule_sections')
        .select('sort_order')
        .eq('version_id', versionId)
        .order('sort_order', ascending: false)
        .limit(1);
    final next = last.isEmpty ? 1 : (last.first['sort_order'] as int) + 1;
    await _client.from('club_rule_sections').insert({
      'version_id': versionId,
      'sort_order': next,
      'title': section.title,
      'body': section.body,
    });
  });

  @override
  Future<void> deleteSection(String sectionId) =>
      _write(() => _client.from('club_rule_sections').delete().eq('id', sectionId));

  @override
  Future<void> reorderSections(List<String> sectionIds) => _write(() async {
    // (version_id, sort_order) is unique: move out of the way first.
    for (var i = 0; i < sectionIds.length; i++) {
      await _client
          .from('club_rule_sections')
          .update({'sort_order': 1000 + i})
          .eq('id', sectionIds[i]);
    }
    for (var i = 0; i < sectionIds.length; i++) {
      await _client
          .from('club_rule_sections')
          .update({'sort_order': i + 1})
          .eq('id', sectionIds[i]);
    }
  });

  @override
  Future<void> publishNewVersion(String versionLabel) => _write(
    () => _client.rpc<void>(
      'club_publish_rules_version',
      params: {'new_version': versionLabel},
    ),
  );

  // ---- Announcements & settings ----

  @override
  Future<void> createAnnouncement({
    required String title,
    required String body,
    required Audience audience,
  }) => _write(
    () => _client.from('club_announcements').insert({
      'title': title,
      'body': body,
      'audience': audience.name,
    }),
  );

  @override
  Future<void> deleteAnnouncement(String announcementId) => _write(
    () => _client.from('club_announcements').delete().eq('id', announcementId),
  );

  @override
  Future<void> setMyAppColor(String? hex) => _write(() async {
    final id = _userId;
    final club = currentClub.value;
    if (id == null || club == null) return;
    await _client
        .from('club_members')
        .update({'app_color': hex})
        .eq('id', id);
    currentClub.value = club.withAppColor(hex);
  });

  @override
  Future<void> saveSettings(ClubSettings settings) => _write(
    () => _client
        .from('club_settings')
        .update({
          'yellows_per_suspension': settings.yellowsPerSuspension,
          if (settings.lockHoursSupported)
            'rsvp_lock_hours': settings.rsvpLockHours,
        })
        .eq('id', true),
  );

  // ===========================================================================
  // Planning (0006)
  // ===========================================================================

  static const _mediaBucket = 'club-exercise-media';

  String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  Future<List<TrainingTemplate>> fetchTemplates() async {
    final rows = await _client
        .from('club_training_templates')
        .select()
        .order('weekday')
        .order('start_time');
    return [
      for (final r in rows)
        TrainingTemplate(
          id: r['id'] as String,
          weekday: r['weekday'] as int,
          startMinutes: TrainingTemplate.parseMinutes(
            r['start_time'] as String,
          ),
          endMinutes: TrainingTemplate.parseMinutes(r['end_time'] as String),
          place: r['place'] as String,
          defaultFocus: r['default_focus'] as String?,
          validFrom: DateTime.parse(r['valid_from'] as String),
          validTo: r['valid_to'] == null
              ? null
              : DateTime.parse(r['valid_to'] as String),
          active: r['active'] != false,
        ),
    ];
  }

  @override
  Future<void> saveTemplate(TrainingTemplate t) => _write(() async {
    final row = {
      'weekday': t.weekday,
      'start_time': TrainingTemplate.formatMinutes(t.startMinutes),
      'end_time': TrainingTemplate.formatMinutes(t.endMinutes),
      'place': t.place,
      'default_focus': t.defaultFocus,
      'valid_from': _dateOnly(t.validFrom),
      'valid_to': t.validTo == null ? null : _dateOnly(t.validTo!),
      'active': t.active,
    };
    if (t.id.isEmpty) {
      await _client.from('club_training_templates').insert(row);
    } else {
      await _client.from('club_training_templates').update(row).eq('id', t.id);
    }
  });

  @override
  Future<void> deleteTemplate(String templateId) => _write(
    () => _client.from('club_training_templates').delete().eq('id', templateId),
  );

  @override
  Future<int> generateSessions(DateTime from, DateTime to) => _write(() async {
    final created = await _client.rpc<int>(
      'club_generate_training_sessions',
      params: {'from_date': _dateOnly(from), 'to_date': _dateOnly(to)},
    );
    return created;
  });

  @override
  Future<void> moveSession(String sessionId, DateTime start, DateTime end) =>
      _write(
        // The database keeps original_starts_at and tells the players.
        () => _client
            .from('club_training_sessions')
            .update({
              'starts_at': start.toUtc().toIso8601String(),
              'ends_at': end.toUtc().toIso8601String(),
            })
            .eq('id', sessionId),
      );

  @override
  Future<void> setPlanPublished(String sessionId, {required bool published}) =>
      _write(
        () => _client
            .from('club_training_sessions')
            .update({'plan_published': published})
            .eq('id', sessionId),
      );

  Exercise _exercise(Map<String, dynamic> r) => Exercise(
    id: r['id'] as String,
    name: r['name'] as String,
    category: ExerciseCategory.fromDb(r['category'] as String),
    description: (r['description'] as String?) ?? '',
    purpose: (r['purpose'] as String?) ?? '',
    benefits: (r['benefits'] as String?) ?? '',
    durationMin: (r['duration_min'] as int?) ?? 15,
    minPlayers: (r['min_players'] as int?) ?? 1,
    maxPlayers: r['max_players'] as int?,
    intensity: ExerciseIntensity.values.byName(
      (r['intensity'] as String?) ?? 'medium',
    ),
    equipment: r['equipment'] as String?,
    mediaType: ExerciseMedia.values.byName(
      (r['media_type'] as String?) ?? 'none',
    ),
    youtubeUrl: r['youtube_url'] as String?,
    imagePath: r['image_path'] as String?,
    archived: r['archived'] == true,
  );

  @override
  Future<List<Exercise>> fetchExercises() async {
    final rows = await _client.from('club_exercises').select().order('name');
    return [for (final r in rows) _exercise(r)];
  }

  @override
  Future<String> saveExercise(Exercise e) => _write(() async {
    final row = {
      'name': e.name,
      'category': e.category.dbValue,
      'description': e.description,
      'purpose': e.purpose,
      'benefits': e.benefits,
      'duration_min': e.durationMin,
      'min_players': e.minPlayers,
      'max_players': e.maxPlayers,
      'intensity': e.intensity.name,
      'equipment': e.equipment,
      'media_type': e.mediaType.name,
      'youtube_url': e.mediaType == ExerciseMedia.youtube ? e.youtubeUrl : null,
      'image_path': e.mediaType == ExerciseMedia.image ? e.imagePath : null,
      'archived': e.archived,
    };
    if (e.id.isEmpty) {
      final created = await _client
          .from('club_exercises')
          .insert(row)
          .select('id')
          .single();
      return created['id'] as String;
    }
    await _client.from('club_exercises').update(row).eq('id', e.id);
    return e.id;
  });

  @override
  Future<bool> deleteOrArchiveExercise(String exerciseId) async {
    final used = await _client
        .from('club_session_exercises')
        .select('id')
        .eq('exercise_id', exerciseId)
        .limit(1);
    if (used.isNotEmpty) {
      await setExerciseArchived(exerciseId, archived: true);
      return true;
    }
    await _write(() => _client.from('club_exercises').delete().eq('id', exerciseId));
    return false;
  }

  @override
  Future<void> setExerciseArchived(
    String exerciseId, {
    required bool archived,
  }) => _write(
    () => _client
        .from('club_exercises')
        .update({'archived': archived})
        .eq('id', exerciseId),
  );

  @override
  Future<String> uploadExerciseImage(List<int> bytes, String fileName) async {
    final safe = fileName.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9._-]'),
      '_',
    );
    final ext = safe.contains('.') ? safe.split('.').last : 'jpg';
    final club = await _club();
    final path = '${club.id}/${DateTime.now().millisecondsSinceEpoch}-$safe';
    try {
      await _client.storage
          .from(_mediaBucket)
          .uploadBinary(
            path,
            Uint8List.fromList(bytes),
            fileOptions: sb.FileOptions(
              contentType: switch (ext) {
                'png' => 'image/png',
                'webp' => 'image/webp',
                'gif' => 'image/gif',
                _ => 'image/jpeg',
              },
            ),
          );
    } on sb.StorageException catch (e) {
      throw AppFailure(
        'Δεν ανέβηκε η εικόνα (${e.statusCode ?? '?'}). '
        'Έλεγξε ότι το μέγεθος είναι έως 5 MB.',
        code: 'upload_failed',
        details: 'storage: ${e.message}',
      );
    }
    return path;
  }

  @override
  Future<Map<String, String>> exerciseImageUrls(List<String> paths) async {
    if (paths.isEmpty) return const {};
    try {
      final signed = await _client.storage
          .from(_mediaBucket)
          .createSignedUrlsResult(paths, 3600);
      return {
        for (final s in signed.whereType<sb.SignedUrlSuccess>())
          s.path: s.signedUrl,
      };
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<List<SessionExercise>> fetchSessionPlan(String sessionId) async {
    final rows = await _client
        .from('club_session_exercises')
        .select()
        .eq('session_id', sessionId)
        .order('sort_order');
    return [
      for (final r in rows)
        SessionExercise(
          id: r['id'] as String,
          sessionId: r['session_id'] as String,
          exerciseId: r['exercise_id'] as String,
          sortOrder: r['sort_order'] as int,
          durationMin: r['duration_min'] as int?,
          notes: r['notes'] as String?,
        ),
    ];
  }

  @override
  Future<void> saveSessionPlan(String sessionId, List<SessionExercise> items) =>
      _write(() async {
        await _client
            .from('club_session_exercises')
            .delete()
            .eq('session_id', sessionId);
        if (items.isEmpty) return;
        await _client.from('club_session_exercises').insert([
          for (var i = 0; i < items.length; i++)
            {
              'session_id': sessionId,
              'exercise_id': items[i].exerciseId,
              'sort_order': i + 1,
              'duration_min': items[i].durationMin,
              'notes': items[i].notes,
            },
        ]);
      });

  double? _num(Object? v) => v == null ? null : (v as num).toDouble();

  @override
  Future<List<PlayerStats>> fetchPlayerStats({String? memberId}) =>
      _write(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'club_player_attendance_stats',
          params: {'p_profile': memberId},
        );
        return [
          for (final r in rows.cast<Map<String, dynamic>>())
            PlayerStats(
              memberId: r['profile_id'] as String,
              fullName: (r['full_name'] as String?) ?? '',
              shirtNumber: r['shirt_number'] as int?,
              sessionsTotal: (r['sessions_total'] as int?) ?? 0,
              attended: (r['attended'] as int?) ?? 0,
              attendancePct: _num(r['attendance_pct']),
              last4Total: (r['last4_total'] as int?) ?? 0,
              last4Attended: (r['last4_attended'] as int?) ?? 0,
              last4Pct: _num(r['last4_pct']),
              currentStreak: (r['current_streak'] as int?) ?? 0,
              lastAbsence: r['last_absence'] == null
                  ? null
                  : DateTime.parse(r['last_absence'] as String).toLocal(),
              answered: (r['answered'] as int?) ?? 0,
              responseRate: _num(r['response_rate']),
              noShows: (r['no_shows'] as int?) ?? 0,
              matchesPlayed: (r['matches_played'] as int?) ?? 0,
            ),
        ];
      });

  @override
  Future<List<SessionAttendanceStat>> fetchTeamSessionStats() => _write(
    () async {
      final rows = await _client.rpc<List<dynamic>>('club_team_session_attendance');
      return [
        for (final r in rows.cast<Map<String, dynamic>>())
          SessionAttendanceStat(
            sessionId: r['session_id'] as String,
            startsAt: DateTime.parse(r['starts_at'] as String).toLocal(),
            weekday: r['weekday'] as int,
            present: r['present'] as int,
            expected: r['expected'] as int,
            pct: _num(r['pct']),
          ),
      ];
    },
  );

  @override
  Future<TeamAverage> fetchTeamAverage() async {
    try {
      final rows = await _client.rpc<List<dynamic>>('club_team_average_attendance');
      if (rows.isEmpty) return const TeamAverage();
      final r = rows.first as Map<String, dynamic>;
      return TeamAverage(
        seasonPct: _num(r['season_pct']),
        last4Pct: _num(r['last4_pct']),
      );
    } catch (_) {
      return const TeamAverage(); // Before migration 0007.
    }
  }

  @override
  Future<List<String>> fetchSessionIdsUsingExercise(String exerciseId) async {
    final rows = await _client
        .from('club_session_exercises')
        .select('session_id')
        .eq('exercise_id', exerciseId);
    return [for (final r in rows) r['session_id'] as String];
  }

  // ===========================================================================
  // Equipment (0011)
  // ===========================================================================

  /// Runs a read; a database without migration 0011 gets a clear message.
  Future<T> _equipmentRead<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on sb.PostgrestException catch (e) {
      throw postgrestFailure(e.code, e.message, e.details);
    }
  }

  @override
  Future<List<EquipmentItem>> fetchEquipmentItems() => _equipmentRead(() async {
    final rows = await _client
        .from('club_equipment_items')
        .select()
        .order('sort_order')
        .order('name');
    return [
      for (final r in rows)
        EquipmentItem(
          id: r['id'] as String,
          name: r['name'] as String,
          description: r['description'] as String?,
          archived: r['archived'] == true,
        ),
    ];
  });

  @override
  Future<void> saveEquipmentItem(EquipmentItem item) => _write(() async {
    final row = {
      'name': item.name,
      'description': item.description,
      'archived': item.archived,
    };
    if (item.id.isEmpty) {
      await _client.from('club_equipment_items').insert(row);
    } else {
      await _client.from('club_equipment_items').update(row).eq('id', item.id);
    }
  });

  @override
  Future<bool> deleteOrArchiveEquipmentItem(String itemId) async {
    final used = await _equipmentRead(
      () => _client
          .from('club_equipment_issues')
          .select('id')
          .eq('item_id', itemId)
          .limit(1),
    );
    if (used.isNotEmpty) {
      await setEquipmentItemArchived(itemId, archived: true);
      return true;
    }
    await _write(
      () => _client.from('club_equipment_items').delete().eq('id', itemId),
    );
    return false;
  }

  @override
  Future<void> setEquipmentItemArchived(
    String itemId, {
    required bool archived,
  }) => _write(
    () => _client
        .from('club_equipment_items')
        .update({'archived': archived})
        .eq('id', itemId),
  );

  @override
  Future<List<EquipmentIssue>> fetchEquipmentIssues() =>
      _equipmentRead(() async {
        final rows = await _client
            .from('club_equipment_issues')
            .select('*, item:equipment_items(name)')
            .order('given_on', ascending: false)
            .order('created_at', ascending: false);
        return [
          for (final r in rows)
            EquipmentIssue(
              id: r['id'] as String,
              itemId: r['item_id'] as String,
              itemName:
                  ((r['item'] as Map<String, dynamic>?)?['name'] as String?) ??
                  '',
              memberId: r['member_id'] as String,
              quantity: (r['quantity'] as int?) ?? 1,
              size: r['size'] as String?,
              note: r['note'] as String?,
              givenOn: DateTime.parse(r['given_on'] as String),
              returnedOn: switch (r['returned_on']) {
                final String d => DateTime.tryParse(d),
                _ => null,
              },
            ),
        ];
      });

  Map<String, Object?> _issueRow(EquipmentIssueInput input) => {
    'item_id': input.itemId,
    'member_id': input.memberId,
    'quantity': input.quantity,
    'size': input.size,
    'note': input.note,
    'given_on': _dateOnly(input.givenOn),
    'returned_on': input.returnedOn == null
        ? null
        : _dateOnly(input.returnedOn!),
  };

  @override
  Future<void> addEquipmentIssues(List<EquipmentIssueInput> inputs) {
    if (inputs.isEmpty) return Future.value();
    return _write(
      () => _client.from('club_equipment_issues').insert([
        for (final input in inputs) _issueRow(input),
      ]),
    );
  }

  @override
  Future<void> updateEquipmentIssue(
    String issueId,
    EquipmentIssueInput input,
  ) => _write(
    () => _client
        .from('club_equipment_issues')
        .update(_issueRow(input))
        .eq('id', issueId),
  );

  @override
  Future<void> setEquipmentReturned(String issueId, DateTime? returnedOn) =>
      _write(
        () => _client
            .from('club_equipment_issues')
            .update({
              'returned_on': returnedOn == null ? null : _dateOnly(returnedOn),
            })
            .eq('id', issueId),
      );

  @override
  Future<void> deleteEquipmentIssue(String issueId) =>
      _write(() => _client.from('club_equipment_issues').delete().eq('id', issueId));
}

/// The manage-member Edge Function is missing (or named differently).
AppFailure functionMissing(String details) => AppFailure(
  'Η λειτουργία διαχείρισης δεν έχει εγκατασταθεί στο Supabase '
  '(Edge Function με όνομα «manage-member»).',
  code: 'function_missing',
  details: details,
);

/// Turns a database error into a message that says what to do.
AppFailure postgrestFailure(String? code, String message, Object? details) {
  final technical =
      '${code ?? '?'}: $message${details == null ? '' : ' ($details)'}';
  final text = message.toLowerCase();
  AppFailure failure(String m, String c) =>
      AppFailure(m, code: c, details: technical);

  // Migration 0015: the signed-in member is a spectator (read-only).
  if (code == '42501' && text.contains('λειτουργία θεατή')) {
    return const ReadOnlyFailure();
  }

  if (code == 'P0001' && text.contains('match rsvp locked')) {
    return failure(
      'Οι απαντήσεις για αυτόν τον αγώνα έκλεισαν. Επικοινώνησε με τον προπονητή.',
      'match_rsvp_locked',
    );
  }
  if ((code == 'PGRST205' || code == '42P01') &&
      text.contains('match_attendance')) {
    return failure(
      'Η βάση χρειάζεται ενημέρωση για τη συμμετοχή στους αγώνες (τρέξε το SQL 0013_match_attendance).',
      'needs_migration_0013',
    );
  }
  if (code == 'P0001' && text.contains('rsvp locked')) {
    return failure(
      'Οι απαντήσεις για αυτή την προπόνηση έκλεισαν. Επικοινώνησε με τον προπονητή.',
      'rsvp_locked',
    );
  }
  if ((code == 'PGRST205' || code == '42P01') && text.contains('equipment')) {
    return failure(
      'Η βάση χρειάζεται ενημέρωση για τον εξοπλισμό (τρέξε το SQL 0011_equipment).',
      'needs_migration_0011',
    );
  }
  if (code == '23505' && text.contains('shirt_number')) {
    return failure(
      'Ο αριθμός φανέλας χρησιμοποιείται ήδη από άλλο μέλος.',
      'duplicate_shirt_number',
    );
  }
  if (code == '23505') {
    return failure('Υπάρχει ήδη εγγραφή με τα ίδια στοιχεία.', 'duplicate');
  }
  if (code == '23514' && text.contains('position')) {
    return failure(
      'Η βάση χρειάζεται ενημέρωση για τις νέες θέσεις (τρέξε το SQL 0004_positions).',
      'needs_migration_0004',
    );
  }
  if (code == '23514') {
    return failure('Μη έγκυρη τιμή. Έλεγξε τα στοιχεία.', 'invalid_value');
  }
  const profileNames = [
    'member_season_stats',
    'height_cm',
    'weight_kg',
    'preferred_foot',
    'joined_on',
    'favourite_positions',
    'alternative_positions',
    'photo_path',
  ];
  if (profileNames.any(text.contains)) {
    return failure(
      'Η βάση χρειάζεται ενημέρωση για το προφίλ παίκτη (τρέξε το SQL 0008_player_profile).',
      'needs_migration_0008',
    );
  }
  if (code == 'PGRST204' ||
      code == '42703' ||
      code == '42883' ||
      code == 'PGRST202') {
    return failure(
      'Η βάση χρειάζεται ενημέρωση (τρέξε τα SQL 0004 και 0005).',
      'needs_migration',
    );
  }
  if (code == '23503') {
    return failure(
      'Χρησιμοποιείται αλλού (π.χ. σε αγώνες). Διάγραψε πρώτα εκείνα.',
      'in_use',
    );
  }
  if (code == '42501') {
    // Our guard triggers raise 42501 with an explanation in English.
    return failure('Δεν έχεις δικαίωμα για αυτή την αλλαγή.', 'forbidden');
  }
  return failure('Κάτι πήγε στραβά στη βάση. Δοκίμασε ξανά.', 'database');
}
