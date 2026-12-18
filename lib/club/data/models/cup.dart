import 'football_match.dart';
import 'management.dart';

/// A match between two other teams, as the results lists show it: a cup
/// match ([CupResult]) or a league match (LeagueResult).
abstract interface class TeamsResult {
  String get roundLabel;
  String get homeTeamId;
  String get homeTeam;
  String get awayTeamId;
  String get awayTeam;
  DateTime? get kickoff;

  /// "2 – 1", or null before the match is played.
  String? get scoreLabel;
}

/// A cup match between two other teams (migration 0010, cup_results).
/// Our own cup matches are [FootballMatch]es.
class CupResult implements TeamsResult {
  const CupResult({
    required this.id,
    required this.season,
    required this.phase,
    required this.roundLabel,
    required this.homeTeamId,
    required this.homeTeam,
    required this.awayTeamId,
    required this.awayTeam,
    this.kickoff,
    this.homeScore,
    this.awayScore,
  });

  final String id;
  final String season;
  final CupPhase phase;
  @override
  final String roundLabel;
  @override
  final String homeTeamId;
  @override
  final String homeTeam;
  @override
  final String awayTeamId;
  @override
  final String awayTeam;
  @override
  final DateTime? kickoff;
  final int? homeScore;
  final int? awayScore;

  bool get isPlayed => homeScore != null && awayScore != null;

  @override
  String? get scoreLabel => isPlayed ? '$homeScore – $awayScore' : null;
}

/// The editable fields of a [CupResult].
class CupResultInput {
  const CupResultInput({
    required this.season,
    required this.phase,
    required this.roundLabel,
    required this.homeTeamId,
    required this.awayTeamId,
    this.kickoff,
    this.homeScore,
    this.awayScore,
  });

  final String season;
  final CupPhase phase;
  final String roundLabel;
  final String homeTeamId;
  final String awayTeamId;
  final DateTime? kickoff;
  final int? homeScore;
  final int? awayScore;
}

/// One match of the cup league phase, ours or not, in home–away terms.
class _Game {
  const _Game(this.home, this.away, this.homeScore, this.awayScore);

  final Team home;
  final Team away;
  final int? homeScore;
  final int? awayScore;
}

/// The cup table: phases A and B together (one round, everyone plays everyone
/// once), worked out from our cup matches and [others]. Teams that have a
/// fixture but no result yet are listed with zeros.
///
/// Order: points, goal difference, goals for, then name.
List<StandingRow> computeCupTable({
  required Team us,
  required Iterable<FootballMatch> ourMatches,
  required Iterable<CupResult> others,
}) {
  final games = <_Game>[
    for (final m in ourMatches)
      if (m.competition == Competition.cup &&
          (m.cupPhase ?? CupPhase.phaseA).isLeaguePhase)
        () {
          final them = Team(id: m.opponentId ?? m.opponent, name: m.opponent);
          return m.isHome
              ? _Game(us, them, m.ourScore, m.theirScore)
              : _Game(them, us, m.theirScore, m.ourScore);
        }(),
    for (final r in others)
      if (r.phase.isLeaguePhase)
        _Game(
          Team(id: r.homeTeamId, name: r.homeTeam),
          Team(id: r.awayTeamId, name: r.awayTeam),
          r.homeScore,
          r.awayScore,
        ),
  ];

  final rows = <String, _Row>{};
  _Row rowOf(Team t) =>
      rows.putIfAbsent(t.id, () => _Row(t, isUs: t.id == us.id));

  for (final g in games) {
    final home = rowOf(g.home);
    final away = rowOf(g.away);
    if (g.homeScore == null || g.awayScore == null) continue;
    home.add(g.homeScore!, g.awayScore!);
    away.add(g.awayScore!, g.homeScore!);
  }

  final sorted = rows.values.toList()
    ..sort((a, b) {
      final byPoints = b.points.compareTo(a.points);
      if (byPoints != 0) return byPoints;
      final byDiff = (b.gf - b.ga).compareTo(a.gf - a.ga);
      if (byDiff != 0) return byDiff;
      final byGoals = b.gf.compareTo(a.gf);
      if (byGoals != 0) return byGoals;
      return a.team.name.compareTo(b.team.name);
    });

  return [
    for (var i = 0; i < sorted.length; i++)
      StandingRow(
        id: 'cup_${sorted[i].team.id}',
        teamId: sorted[i].team.id,
        position: i + 1,
        team: sorted[i].team.name,
        played: sorted[i].won + sorted[i].drawn + sorted[i].lost,
        won: sorted[i].won,
        drawn: sorted[i].drawn,
        lost: sorted[i].lost,
        goalsFor: sorted[i].gf,
        goalsAgainst: sorted[i].ga,
        points: sorted[i].points,
        isUs: sorted[i].isUs,
      ),
  ];
}

class _Row {
  _Row(this.team, {required this.isUs});

  final Team team;
  final bool isUs;
  var won = 0;
  var drawn = 0;
  var lost = 0;
  var gf = 0;
  var ga = 0;

  int get points => won * 3 + drawn;

  void add(int scored, int conceded) {
    gf += scored;
    ga += conceded;
    if (scored > conceded) {
      won++;
    } else if (scored == conceded) {
      drawn++;
    } else {
      lost++;
    }
  }
}
