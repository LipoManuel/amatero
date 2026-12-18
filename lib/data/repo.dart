import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get db => Supabase.instance.client;

class Union {
  Union(this.id, this.name);
  final String id;
  final String name;
}

class Season {
  Season(this.id, this.unionId, this.name);
  final String id;
  final String unionId;
  final String name;
}

class Competition {
  Competition(this.id, this.seasonId, this.name);
  final String id;
  final String seasonId;
  final String name;
}

class Match {
  Match.fromJson(Map<String, dynamic> j)
      : matchday = j['matchday'] as int,
        kickoff = j['kickoff'] == null ? null : DateTime.parse(j['kickoff'] as String).toLocal(),
        venue = j['venue'] as String?,
        home = (j['home'] as Map)['name'] as String,
        away = (j['away'] as Map)['name'] as String,
        homeScore = j['home_score'] as int?,
        awayScore = j['away_score'] as int?,
        htHome = j['ht_home'] as int?,
        htAway = j['ht_away'] as int?,
        reportStatus = j['report_status'] as String? ?? 'none',
        status = j['status'] as String;
  final int? htHome, htAway;
  final String reportStatus;
  bool get atHalftime => reportStatus == 'halftime' && htHome != null && htAway != null && status != 'finished';
  final int matchday;
  final DateTime? kickoff;
  final String? venue;
  final String home;
  final String away;
  final int? homeScore;
  final int? awayScore;
  final String status;
  bool get finished => status == 'finished';
}

class StandingRow {
  StandingRow.fromJson(Map<String, dynamic> j)
      : club = j['club_name'] as String,
        played = j['played'] as int,
        won = j['won'] as int,
        drawn = j['drawn'] as int,
        lost = j['lost'] as int,
        goalsFor = j['goals_for'] as int,
        goalsAgainst = j['goals_against'] as int,
        goalDiff = j['goal_diff'] as int,
        points = j['points'] as int;
  /// Ομάδα χωρίς αγώνες ακόμα: όλα μηδέν.
  StandingRow.empty(this.club)
      : played = 0,
        won = 0,
        drawn = 0,
        lost = 0,
        goalsFor = 0,
        goalsAgainst = 0,
        goalDiff = 0,
        points = 0;
  final String club;
  final int played, won, drawn, lost, goalsFor, goalsAgainst, goalDiff, points;
}

class Profile {
  Profile.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        email = j['email'] as String,
        fullName = j['full_name'] as String?,
        position = j['position'] as String?,
        phone = j['phone'] as String?,
        role = j['role'] as String,
        status = j['status'] as String,
        unionName = (j['unions'] as Map?)?['name'] as String?,
        unionCity = (j['unions'] as Map?)?['city'] as String?,
        unionRegion = (j['unions'] as Map?)?['region'] as String?,
        clubName = (j['clubs'] as Map?)?['name'] as String?,
        clubCity = (j['clubs'] as Map?)?['city'] as String?,
        unionRequest = _one(j['union_requests']),
        clubRequest = _one(j['club_requests']),
        unionId = j['union_id'] as String?,
        organization = j['organization'] as String?,
        licenseNo = j['license_no'] as String?,
        createdAt = DateTime.parse(j['created_at'] as String).toLocal();
  final String id, email, role, status;
  final String? fullName, position, phone, unionName, unionId, organization, licenseNo;
  final String? unionCity, unionRegion, clubName, clubCity;

  /// Πόλη για φίλτρα: του σωματείου για σωματεία, της Ένωσης για Ενώσεις.
  String? get city => switch (role) {
        'club_admin' => clubCity ?? clubRequest?['city'] as String?,
        'eps_admin' => unionCity ?? unionRequest?['city'] as String?,
        _ => null,
      };

  String? get region => unionRegion ?? unionRequest?['region'] as String?;
  final DateTime createdAt;
  final Map<String, dynamic>? unionRequest;
  final Map<String, dynamic>? clubRequest;
}

Map<String, dynamic>? _one(dynamic v) => v is List ? (v.isEmpty ? null : v.first as Map<String, dynamic>) : v as Map<String, dynamic>?;

class UnionMember {
  UnionMember.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        fullName = j['full_name'] as String,
        title = j['title'] as String,
        email = j['email'] as String?,
        phone = j['phone'] as String?,
        canManage = j['can_manage'] as bool,
        hasAccount = j['profile_id'] != null;
  final String id, fullName, title;
  final String? email, phone;
  final bool canManage, hasAccount;
}

class UnionInfo {
  UnionInfo.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        name = j['name'] as String,
        city = j['city'] as String?,
        region = j['region'] as String?,
        president = (j['president'] as Map?)?['full_name'] as String?;
  final String id, name;
  final String? city, region, president;
}

const roleLabels = {
  'super_admin': 'Super Admin',
  'eps_admin': 'Ένωση (ΕΠΣ)',
  'club_admin': 'Σωματείο',
  'referee': 'Διαιτητής',
  'scout': 'Scout',
  'agent': 'Μάνατζερ',
};

/// Σεζόν όπως τη διαχειρίζεται η Ένωση.
class SeasonInfo {
  SeasonInfo.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        name = j['name'] as String,
        isCurrent = j['is_current'] as bool,
        regulations = j['regulations'] as String?;
  final String id, name;
  final bool isCurrent;
  final String? regulations;
}

/// Πρωτάθλημα ή κύπελλο, με τις ομάδες που συμμετέχουν.
class CompetitionInfo {
  CompetitionInfo.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        name = j['name'] as String,
        category = j['category'] as String?,
        ageGroup = j['age_group'] as String?,
        kind = j['kind'] as String,
        sortOrder = j['sort_order'] as int,
        settings = Map<String, dynamic>.from(j['settings'] as Map? ?? const {}),
        clubIds = {for (final r in (j['competition_clubs'] as List? ?? const [])) (r as Map)['club_id'] as String};
  final String id, name, kind;
  final String? category, ageGroup;
  final int sortOrder;
  final Set<String> clubIds;
  final Map<String, dynamic> settings;
  bool get isCup => kind == 'cup';
}

class ClubLite {
  ClubLite.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        name = j['name'] as String,
        city = j['city'] as String?;
  final String id, name;
  final String? city;
}

/// Άνοδος, υποβιβασμός και μπαράζ μιας κατηγορίας, από το `competitions.settings`.
class TableZones {
  TableZones.fromSettings(Map<String, dynamic> s)
      : promote = (s['promote_count'] as num?)?.toInt() ?? 0,
        promoteTo = s['promote_to'] as String?,
        relegate = (s['relegate_count'] as num?)?.toInt() ?? 0,
        relegateTo = s['relegate_to'] as String?,
        barrage = [for (final p in (s['barrage_positions'] as List? ?? const [])) (p as num).toInt()],
        barrageNote = s['barrage_note'] as String?,
        tiebreak = s['tiebreak'] as String? ?? 'h2h';
  final int promote, relegate;
  /// h2h: πρώτα οι μεταξύ τους αγώνες. gd: πρώτα η γενική διαφορά τερμάτων.
  final String tiebreak;
  final String? promoteTo, relegateTo, barrageNote;
  final List<int> barrage;

  bool get isEmpty => promote == 0 && relegate == 0 && barrage.isEmpty;

  /// Ζώνη για τη θέση `i` (από 0) σε πίνακα `n` ομάδων: up, down, barrage ή null.
  String? zoneAt(int i, int n) {
    if (i < promote) return 'up';
    if (relegate > 0 && i >= n - relegate) return 'down';
    if (barrage.contains(i + 1)) return 'barrage';
    return null;
  }

  /// Υπόμνημα: (ζώνη, κείμενο).
  List<(String, String)> legend() => [
        if (promote > 0) ('up', 'Άνοδος${promoteTo?.isNotEmpty == true ? ' στη $promoteTo' : ''}'),
        if (barrage.isNotEmpty) ('barrage', barrageNote?.isNotEmpty == true ? barrageNote! : 'Μπαράζ'),
        if (relegate > 0) ('down', 'Υποβιβασμός${relegateTo?.isNotEmpty == true ? ' στη $relegateTo' : ''}'),
      ];

  String summary() => [
        if (promote > 0)
          '${promote == 1 ? 'Ανεβαίνει ο 1ος' : 'Ανεβαίνουν οι $promote πρώτοι'}${promoteTo?.isNotEmpty == true ? ' (→ $promoteTo)' : ''}',
        if (barrage.isNotEmpty) 'Μπαράζ: ${barrage.map((p) => '$pη').join(', ')} θέση',
        if (relegate > 0)
          '${relegate == 1 ? 'Πέφτει ο τελευταίος' : 'Πέφτουν οι $relegate τελευταίοι'}${relegateTo?.isNotEmpty == true ? ' (→ $relegateTo)' : ''}',
      ].join(' · ');
}

const tiebreakLabels = {
  'h2h': 'Μεταξύ τους αγώνες (βαθμοί, διαφορά, γκολ), μετά γενική διαφορά τερμάτων και γκολ',
  'gd': 'Γενική διαφορά τερμάτων, μετά γκολ υπέρ, μετά μεταξύ τους αγώνες',
};

/// Ταξινόμηση βαθμολογίας με κριτήρια ισοβαθμίας.
/// `results`: τελικοί αγώνες κανονικής φάσης ως (γηπεδούχος, φιλοξενούμενος, γκολ γηπ., γκολ φιλ.),
/// με το ίδιο κλειδί που επιστρέφει το `key`.
List<T> sortStandings<T>(
  List<T> rows, {
  required String Function(T) key,
  required String Function(T) name,
  required int Function(T) pts,
  required int Function(T) gd,
  required int Function(T) gf,
  required List<(String, String, int, int)> results,
  String tiebreak = 'h2h',
}) {
  final byPts = <int, List<T>>{};
  for (final r in rows) {
    byPts.putIfAbsent(pts(r), () => []).add(r);
  }
  final out = <T>[];
  for (final p in byPts.keys.toList()..sort((a, b) => b - a)) {
    final group = byPts[p]!;
    final mini = <String, List<int>>{for (final r in group) key(r): [0, 0, 0]}; // βαθμοί, διαφορά, γκολ
    if (group.length > 1) {
      for (final (h, a, hs, as_) in results) {
        if (!mini.containsKey(h) || !mini.containsKey(a)) continue;
        mini[h]![0] += hs > as_ ? 3 : (hs == as_ ? 1 : 0);
        mini[a]![0] += as_ > hs ? 3 : (hs == as_ ? 1 : 0);
        mini[h]![1] += hs - as_;
        mini[a]![1] += as_ - hs;
        mini[h]![2] += hs;
        mini[a]![2] += as_;
      }
    }
    int cmp(T x, T y) {
      final mx = mini[key(x)]!, my = mini[key(y)]!;
      final h2h = [my[0] - mx[0], my[1] - mx[1], my[2] - mx[2]];
      final overall = [gd(y) - gd(x), gf(y) - gf(x)];
      for (final d in tiebreak == 'gd' ? [...overall, ...h2h] : [...h2h, ...overall]) {
        if (d != 0) return d;
      }
      return name(x).compareTo(name(y));
    }

    out.addAll(group..sort(cmp));
  }
  return out;
}

/// Αγωνιστικές 1..100 είναι η κανονική φάση, 101 οι ημιτελικοί και 102 ο τελικός του Final Four.
const semiMatchday = 101, finalMatchday = 102;
String roundLabel(int matchday) => switch (matchday) {
      semiMatchday => 'Ημιτελικοί',
      finalMatchday => 'Τελικός',
      _ => '$matchdayη Αγωνιστική',
    };

/// Αγώνας όπως τον βλέπει η διαχείριση της Ένωσης.
class AdminMatch {
  AdminMatch.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        matchday = j['matchday'] as int,
        stage = j['stage'] as String,
        homeId = j['home_club_id'] as String,
        awayId = j['away_club_id'] as String,
        home = (j['home'] as Map)['name'] as String,
        away = (j['away'] as Map)['name'] as String,
        homeScore = j['home_score'] as int?,
        awayScore = j['away_score'] as int?,
        htHome = j['ht_home'] as int?,
        htAway = j['ht_away'] as int?,
        kickoff = j['kickoff'] == null ? null : DateTime.parse(j['kickoff'] as String).toLocal(),
        venue = j['venue'] as String?,
        refereeId = j['referee_id'] as String?,
        ar1Id = j['ar1_id'] as String?,
        ar2Id = j['ar2_id'] as String?,
        doctor = j['doctor'] as String?,
        observer = j['observer'] as String?,
        reportStatus = j['report_status'] as String? ?? 'none',
        status = j['status'] as String;
  final int? htHome, htAway;
  final DateTime? kickoff;
  final String? venue, refereeId, ar1Id, ar2Id, doctor, observer;

  /// Διαιτητής, Βοηθός Α΄, Βοηθός Β΄.
  List<String?> get crew => [refereeId, ar1Id, ar2Id];
  bool get crewComplete => crew.every((c) => c != null);
  final String reportStatus;
  final String id, stage, homeId, awayId, home, away, status;
  final int matchday;
  final int? homeScore, awayScore;
  bool get finished => status == 'finished' && homeScore != null && awayScore != null;

  AdminMatch copyWith({DateTime? kickoff}) => AdminMatch.fromJson({
        'id': id, 'matchday': matchday, 'stage': stage, 'home_club_id': homeId, 'away_club_id': awayId,
        'home': {'name': home}, 'away': {'name': away}, 'home_score': homeScore, 'away_score': awayScore,
        'ht_home': htHome, 'ht_away': htAway, 'kickoff': (kickoff ?? this.kickoff)?.toIso8601String(),
        'venue': venue, 'referee_id': refereeId, 'ar1_id': ar1Id, 'ar2_id': ar2Id, 'doctor': doctor, 'observer': observer,
        'report_status': reportStatus, 'status': status,
      });
}

class RefAssignment {
  const RefAssignment(this.matchId, this.refereeId, this.homeId, this.awayId, this.kickoff, {this.role = 0});
  final String matchId, refereeId, homeId, awayId;

  /// 0 διαιτητής, 1 βοηθός Α΄, 2 βοηθός Β΄.
  final int role;
  final DateTime? kickoff;
}

String _dayKey(DateTime? d) => d == null ? 'round' : '${d.year}-${d.month}-${d.day}';

const crewRoles = ['Διαιτητής', 'Βοηθός Α΄', 'Βοηθός Β΄'];

/// Προτείνει τριάδα (διαιτητής, βοηθός Α΄, βοηθός Β΄) για τις κενές θέσεις της αγωνιστικής.
/// Κανείς δεν παίρνει δύο αγώνες την ίδια μέρα, προτιμώνται όσοι έχουν λιγότερους ορισμούς στη σεζόν,
/// ο ρόλος του κεντρικού εναλλάσσεται και αποφεύγονται οι ίδιες ομάδες.
Map<String, List<String?>> suggestCrews({
  required List<AdminMatch> round,
  required Map<String, List<String?>> current,
  required List<String> referees,
  required List<RefAssignment> history,
}) {
  final roundIds = {for (final m in round) m.id};
  final load = {for (final r in referees) r: 0};
  final mainLoad = {for (final r in referees) r: 0};
  final withClub = <String, int>{};
  final busy = <String, Set<String>>{for (final r in referees) r: {}};
  void book(String ref, int role, String home, String away, DateTime? day) {
    load[ref] = (load[ref] ?? 0) + 1;
    if (role == 0) mainLoad[ref] = (mainLoad[ref] ?? 0) + 1;
    withClub['$ref|$home'] = (withClub['$ref|$home'] ?? 0) + 1;
    withClub['$ref|$away'] = (withClub['$ref|$away'] ?? 0) + 1;
    busy.putIfAbsent(ref, () => {}).add(_dayKey(day));
  }

  for (final h in history) {
    if (!roundIds.contains(h.matchId)) book(h.refereeId, h.role, h.homeId, h.awayId, h.kickoff);
  }
  final out = {for (final m in round) m.id: List<String?>.of(current[m.id] ?? [null, null, null])};
  for (final m in round) {
    for (var role = 0; role < 3; role++) {
      final r = out[m.id]![role];
      if (r != null) book(r, role, m.homeId, m.awayId, m.kickoff);
    }
  }
  // Πρώτα οι κεντρικοί σε όλους τους αγώνες, μετά οι βοηθοί.
  for (var role = 0; role < 3; role++) {
    for (final m in round) {
      if (out[m.id]![role] != null) continue;
      final day = _dayKey(m.kickoff);
      String? best;
      var bestScore = 1 << 30;
      for (final r in referees) {
        if (busy[r]!.contains(day)) continue;
        final club = (withClub['$r|${m.homeId}'] ?? 0) + (withClub['$r|${m.awayId}'] ?? 0);
        final score = club * 3 + load[r]! * 2 + (role == 0 ? mainLoad[r]! * 3 : 0);
        if (score < bestScore) {
          bestScore = score;
          best = r;
        }
      }
      if (best != null) {
        out[m.id]![role] = best;
        book(best, role, m.homeId, m.awayId, m.kickoff);
      }
    }
  }
  return out;
}

/// Αγώνας όπως τον βλέπει ο διαιτητής που τον έχει αναλάβει.
class RefMatch {
  RefMatch.fromJson(Map<String, dynamic> j, String uid)
      : id = j['id'] as String,
        myRole = j['ar1_id'] == uid
            ? 1
            : j['ar2_id'] == uid
                ? 2
                : 0,
        doctor = j['doctor'] as String?,
        observer = j['observer'] as String?,
        matchday = j['matchday'] as int,
        kickoff = j['kickoff'] == null ? null : DateTime.parse(j['kickoff'] as String).toLocal(),
        venue = j['venue'] as String?,
        home = (j['home'] as Map)['name'] as String,
        away = (j['away'] as Map)['name'] as String,
        homeScore = j['home_score'] as int?,
        awayScore = j['away_score'] as int?,
        htHome = j['ht_home'] as int?,
        htAway = j['ht_away'] as int?,
        reportStatus = j['report_status'] as String? ?? 'none',
        report = Map<String, dynamic>.from(j['report'] as Map? ?? const {}),
        competition = ((j['competitions'] as Map?)?['name'] as String?) ?? '',
        union = ((((j['competitions'] as Map?)?['seasons'] as Map?)?['unions'] as Map?)?['name'] as String?) ?? '';
  final String id, home, away, reportStatus, competition, union;
  final int matchday;
  final DateTime? kickoff;
  final String? venue;
  final int? homeScore, awayScore, htHome, htAway;
  final Map<String, dynamic> report;
  bool get isFinal => reportStatus == 'final';

  /// 0 διαιτητής (συμπληρώνει το φύλλο αγώνα), 1/2 βοηθός.
  final int myRole;
  final String? doctor, observer;
  bool get isReferee => myRole == 0;
}

class Repo {
  static Future<List<Union>> unions() async {
    final rows = await db.from('unions').select('id,name').order('name');
    return [for (final r in rows) Union(r['id'] as String, r['name'] as String)];
  }

  static Future<List<Season>> seasons(String unionId) async {
    final rows = await db.from('seasons').select('id,union_id,name').eq('union_id', unionId).order('name', ascending: false);
    return [for (final r in rows) Season(r['id'] as String, r['union_id'] as String, r['name'] as String)];
  }

  static Future<List<Competition>> competitions(String seasonId) async {
    final rows = await db.from('competitions').select('id,season_id,name').eq('season_id', seasonId).order('sort_order');
    return [for (final r in rows) Competition(r['id'] as String, r['season_id'] as String, r['name'] as String)];
  }

  /// Τίτλος διοργάνωσης, π.χ. «ΕΠΣ Φωκίδας · Α΄ Κατηγορία · 2026–27».
  static Future<String> competitionTitle(String competitionId) async {
    final r = await db.from('competitions').select('name, seasons(name, unions(name))').eq('id', competitionId).single();
    final s = r['seasons'] as Map;
    return '${(s['unions'] as Map)['name']} · ${r['name']} · ${s['name']}';
  }

  /// Ονόματα των ομάδων που συμμετέχουν σε μια διοργάνωση.
  static Future<List<String>> participants(String competitionId) async {
    final rows = await db.from('competition_clubs').select('clubs(name)').eq('competition_id', competitionId);
    return [for (final r in rows) ((r['clubs'] as Map?)?['name'] as String?) ?? ''].where((n) => n.isNotEmpty).toList();
  }

  static Future<Map<String, dynamic>> competitionSettings(String competitionId) async {
    final r = await db.from('competitions').select('settings').eq('id', competitionId).single();
    return Map<String, dynamic>.from(r['settings'] as Map? ?? const {});
  }

  static Future<String?> firstCompetitionId() async {
    final r = await db.from('competitions').select('id').order('sort_order').limit(1);
    return r.isEmpty ? null : r.first['id'] as String;
  }

  static Future<List<Match>> matches(String competitionId) async {
    final rows = await db
        .from('matches')
        .select('matchday,kickoff,venue,home_score,away_score,ht_home,ht_away,report_status,status,home:clubs!matches_home_club_id_fkey(name),away:clubs!matches_away_club_id_fkey(name)')
        .eq('competition_id', competitionId)
        .order('kickoff');
    return [for (final r in rows) Match.fromJson(r)];
  }

  static Future<List<StandingRow>> standings(String competitionId) async {
    final rows = await db
        .from('standings')
        .select()
        .eq('competition_id', competitionId)
        .order('points', ascending: false)
        .order('goal_diff', ascending: false)
        .order('goals_for', ascending: false);
    return [for (final r in rows) StandingRow.fromJson(r)];
  }

  static Future<Profile?> myProfile() async {
    final uid = db.auth.currentUser?.id;
    if (uid == null) return null;
    final r = await db.from('profiles').select('*, unions!profiles_union_id_fkey(name, city, region), clubs!profiles_club_id_fkey(name, city), union_requests(*), club_requests(*)').eq('id', uid).maybeSingle();
    return r == null ? null : Profile.fromJson(r);
  }

  static Future<List<Profile>> profiles() async {
    final rows = await db.from('profiles').select('*, unions!profiles_union_id_fkey(name), union_requests(*), club_requests(*)').order('created_at', ascending: false);
    return [for (final r in rows) Profile.fromJson(r)];
  }

  /// Έγκριση/απόρριψη μέσω της function της βάσης, που ελέγχει ποιος εγκρίνει ποιον.
  static Future<void> setStatus(String profileId, String status) =>
      db.rpc('set_profile_status', params: {'target': profileId, 'new_status': status});

  /// Οριστική διαγραφή χρήστη (μόνο Super Admin).
  static Future<void> deleteUser(String profileId) => db.rpc('delete_user', params: {'target': profileId});

  /// Τι θα σβηστεί μαζί με τον χρήστη: Ενώσεις, σωματεία, άλλοι λογαριασμοί, αγώνες.
  static Future<Map<String, dynamic>> deleteUserPreview(String profileId) async =>
      Map<String, dynamic>.from(await db.rpc('delete_user_preview', params: {'target': profileId}) as Map);

  static Future<Map<String, int>> counts() async {
    Future<int> c(String t) async => (await db.from(t).select('id').count(CountOption.exact)).count;
    final r = await Future.wait([c('unions'), c('clubs'), c('matches'), c('profiles')]);
    return {'unions': r[0], 'clubs': r[1], 'matches': r[2], 'profiles': r[3]};
  }

  static Future<List<UnionInfo>> unionInfos() async {
    final rows = await db.from('unions').select('id,name,city,region,president:profiles!unions_president_id_fkey(full_name)').order('name');
    return [for (final r in rows) UnionInfo.fromJson(r)];
  }

  static Future<List<UnionMember>> members(String unionId) async {
    final rows = await db.from('union_members').select().eq('union_id', unionId).order('created_at');
    return [for (final r in rows) UnionMember.fromJson(r)];
  }

  static Future<void> addMember(String unionId, {required String name, required String title, String? email, String? phone, required bool canManage}) =>
      db.from('union_members').insert({
        'union_id': unionId,
        'full_name': name,
        'title': title,
        'email': (email == null || email.isEmpty) ? null : email,
        'phone': (phone == null || phone.isEmpty) ? null : phone,
        'can_manage': canManage,
      });

  static Future<void> deleteMember(String id) => db.from('union_members').delete().eq('id', id);

  // ---- Διοργανώσεις Ένωσης ----

  static Future<List<SeasonInfo>> seasonInfos(String unionId) async {
    final rows = await db.from('seasons').select('id, name, is_current, regulations').eq('union_id', unionId).order('name', ascending: false);
    return [for (final r in rows) SeasonInfo.fromJson(r)];
  }

  static Future<String> createSeason(String unionId, String name, {required bool isCurrent}) async {
    final r = await db.from('seasons').insert({'union_id': unionId, 'name': name, 'is_current': isCurrent}).select('id').single();
    return r['id'] as String;
  }

  static Future<void> updateSeason(String id, Map<String, dynamic> values) => db.from('seasons').update(values).eq('id', id);

  static Future<void> deleteSeason(String id) => db.from('seasons').delete().eq('id', id);

  static Future<List<CompetitionInfo>> competitionInfos(String seasonId) async {
    final rows = await db
        .from('competitions')
        .select('id, name, category, age_group, kind, sort_order, settings, competition_clubs(club_id)')
        .eq('season_id', seasonId)
        .order('sort_order')
        .order('name');
    return [for (final r in rows) CompetitionInfo.fromJson(r)];
  }

  static Future<String> createCompetition(String seasonId,
      {required String name, required String kind, String? category, String? ageGroup, int sortOrder = 0}) async {
    final r = await db
        .from('competitions')
        .insert({'season_id': seasonId, 'name': name, 'kind': kind, 'category': category, 'age_group': ageGroup, 'sort_order': sortOrder})
        .select('id')
        .single();
    return r['id'] as String;
  }

  static Future<void> deleteCompetition(String id) => db.from('competitions').delete().eq('id', id);

  static Future<List<ClubLite>> unionClubs(String unionId) async {
    final rows = await db.from('clubs').select('id, name, city').eq('union_id', unionId).order('name');
    return [for (final r in rows) ClubLite.fromJson(r)];
  }

  static Future<void> setCompetitionClubs(String competitionId, Set<String> clubIds) async {
    await db.from('competition_clubs').delete().eq('competition_id', competitionId);
    if (clubIds.isNotEmpty) {
      await db.from('competition_clubs').insert([for (final c in clubIds) {'competition_id': competitionId, 'club_id': c}]);
    }
  }

  static Future<void> updateCompetition(String id, Map<String, dynamic> values) => db.from('competitions').update(values).eq('id', id);

  static Future<List<AdminMatch>> adminMatches(String competitionId) async {
    final rows = await db
        .from('matches')
        .select('id, matchday, stage, home_club_id, away_club_id, home_score, away_score, ht_home, ht_away, kickoff, venue, '
            'referee_id, ar1_id, ar2_id, doctor, observer, report_status, status, '
            'home:clubs!matches_home_club_id_fkey(name), away:clubs!matches_away_club_id_fkey(name)')
        .eq('competition_id', competitionId)
        .order('matchday');
    return [for (final r in rows) AdminMatch.fromJson(r)];
  }

  /// Σβήνει τους αγώνες των σταδίων που δίνονται και βάζει τους νέους.
  static Future<void> replaceMatches(String competitionId, {required List<String> stages, required List<Map<String, dynamic>> rows}) async {
    await db.from('matches').delete().eq('competition_id', competitionId).inFilter('stage', stages);
    if (rows.isNotEmpty) {
      await db.from('matches').insert([for (final r in rows) {...r, 'competition_id': competitionId}]);
    }
  }

  static Future<void> updateMatch(String id, Map<String, dynamic> values) => db.from('matches').update(values).eq('id', id);

  /// Εγκεκριμένοι διαιτητές της Ένωσης: (id, ονοματεπώνυμο).
  static Future<List<(String, String)>> unionReferees(String unionId) async {
    final rows = await db
        .from('profiles')
        .select('id, full_name, email')
        .eq('union_id', unionId)
        .eq('role', 'referee')
        .eq('status', 'approved')
        .order('full_name');
    return [for (final r in rows) (r['id'] as String, (r['full_name'] as String?) ?? (r['email'] as String))];
  }

  static const _adminMatchCols = 'id, matchday, stage, home_club_id, away_club_id, home_score, away_score, ht_home, ht_away, kickoff, venue, '
      'referee_id, ar1_id, ar2_id, doctor, observer, report_status, status, '
      'home:clubs!matches_home_club_id_fkey(name), away:clubs!matches_away_club_id_fkey(name)';

  static Future<int> refereeDeadline(String unionId) async {
    final r = await db.from('unions').select('referee_deadline_days').eq('id', unionId).maybeSingle();
    return (r?['referee_deadline_days'] as int?) ?? 3;
  }

  static Future<void> setRefereeDeadline(String unionId, int days) =>
      db.rpc('set_referee_deadline', params: {'p_union': unionId, 'p_days': days});

  /// Όλοι οι ορισμοί διαιτητών της σεζόν (για δίκαιη κατανομή).
  static Future<List<RefAssignment>> seasonAssignments(String seasonId) async {
    final rows = await db
        .from('matches')
        .select('id, referee_id, ar1_id, ar2_id, home_club_id, away_club_id, kickoff, competitions!inner(season_id)')
        .eq('competitions.season_id', seasonId)
        .or('referee_id.not.is.null,ar1_id.not.is.null,ar2_id.not.is.null');
    return [
      for (final r in rows)
        for (final (i, col) in const ['referee_id', 'ar1_id', 'ar2_id'].indexed)
          if (r[col] != null)
            RefAssignment(r['id'] as String, r[col] as String, r['home_club_id'] as String, r['away_club_id'] as String,
                r['kickoff'] == null ? null : DateTime.parse(r['kickoff'] as String).toLocal(),
                role: i),
    ];
  }

  /// Αγώνες της σεζόν με ελλιπή τριάδα διαιτησίας που παίζονται μέχρι [until].
  static Future<List<(AdminMatch, String, String)>> unassignedMatches(String seasonId, DateTime until) async {
    final rows = await db
        .from('matches')
        .select('$_adminMatchCols, competitions!inner(id, name, season_id)')
        .eq('competitions.season_id', seasonId)
        .or('referee_id.is.null,ar1_id.is.null,ar2_id.is.null')
        .eq('status', 'scheduled')
        .gte('kickoff', DateTime.now().toUtc().toIso8601String())
        .lte('kickoff', until.toUtc().toIso8601String())
        .order('kickoff');
    return [
      for (final r in rows)
        (AdminMatch.fromJson(r), (r['competitions'] as Map)['id'] as String, (r['competitions'] as Map)['name'] as String),
    ];
  }

  static Future<List<RefMatch>> myRefereeMatches() async {
    final uid = db.auth.currentUser?.id;
    if (uid == null) return [];
    final rows = await db
        .from('matches')
        .select('id, matchday, kickoff, venue, home_score, away_score, ht_home, ht_away, report_status, report, '
            'home:clubs!matches_home_club_id_fkey(name), away:clubs!matches_away_club_id_fkey(name), '
            'referee_id, ar1_id, ar2_id, doctor, observer, '
            'competitions(name, seasons(name, unions(name)))')
        .or('referee_id.eq.$uid,ar1_id.eq.$uid,ar2_id.eq.$uid')
        .order('kickoff', ascending: true, nullsFirst: false);
    return [for (final r in rows) RefMatch.fromJson(r, uid)];
  }

  static Future<void> submitReport(String matchId,
          {required String stage, required int htHome, required int htAway, int? home, int? away, required Map<String, dynamic> report}) =>
      db.rpc('submit_match_report', params: {
        'p_match': matchId,
        'p_stage': stage,
        'p_ht_home': htHome,
        'p_ht_away': htAway,
        'p_home': home,
        'p_away': away,
        'p_report': report,
      });
}
