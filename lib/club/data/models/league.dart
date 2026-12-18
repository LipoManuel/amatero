import 'cup.dart';
import 'football_match.dart';
import 'management.dart';

/// Per season: the last day the league table typed in by the admin already
/// counts (migration 0014, league_baselines). Our league matches and the
/// [LeagueResult]s played after it are added on top. Without a baseline the
/// table is entered fully by hand, as before.
class LeagueBaseline {
  const LeagueBaseline({required this.season, required this.countedUntil});

  final String season;

  /// A day (the time is ignored).
  final DateTime countedUntil;

  /// Whether a match on [kickoff] comes after the typed-in numbers.
  bool counts(DateTime kickoff) => !kickoff.isBefore(
    DateTime(countedUntil.year, countedUntil.month, countedUntil.day + 1),
  );
}

/// A league match between two other teams (migration 0014, league_results).
/// Our own league matches are [FootballMatch]es.
class LeagueResult implements TeamsResult {
  const LeagueResult({
    required this.id,
    required this.season,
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

/// The editable fields of a [LeagueResult].
class LeagueResultInput {
  const LeagueResultInput({
    required this.season,
    required this.roundLabel,
    required this.homeTeamId,
    required this.awayTeamId,
    this.kickoff,
    this.homeScore,
    this.awayScore,
  });

  final String season;
  final String roundLabel;
  final String homeTeamId;
  final String awayTeamId;
  final DateTime? kickoff;
  final int? homeScore;
  final int? awayScore;
}

/// The league table shown to everyone.
///
/// Without a [baseline] it is [stored] as typed in. With one, [stored] is the
/// starting point (e.g. the official table after the first round, maybe only
/// played + points) and every played league match after
/// [LeagueBaseline.countedUntil] is added: ours from [ourMatches] and the
/// other teams' from [others]. Teams that only appear in those matches start
/// from zero.
///
/// Order: points, goal difference, goals for, the typed-in position, name.
List<StandingRow> computeLeagueTable({
  required List<StandingRow> stored,
  required LeagueBaseline? baseline,
  required Team? us,
  required Iterable<FootballMatch> ourMatches,
  required Iterable<LeagueResult> others,
}) {
  if (baseline == null) return stored;

  final rows = <String, _Acc>{for (final r in stored) r.teamId: _Acc.from(r)};
  _Acc rowOf(String id, String name, {bool isUs = false}) =>
      rows.putIfAbsent(id, () => _Acc(id, name, isUs: isUs));

  void play(_Acc home, _Acc away, int homeScore, int awayScore) {
    home.add(homeScore, awayScore);
    away.add(awayScore, homeScore);
  }

  bool sameSeason(String season) => season.isEmpty || season == baseline.season;

  if (us != null) {
    for (final m in ourMatches) {
      if (m.competition != Competition.league || !m.isPlayed) continue;
      if (!sameSeason(m.season) || !baseline.counts(m.kickoff)) continue;
      final ourRow = rowOf(us.id, us.name, isUs: true);
      final them = rowOf(m.opponentId ?? m.opponent, m.opponent);
      play(ourRow, them, m.ourScore!, m.theirScore!);
    }
  }

  for (final r in others) {
    if (!r.isPlayed || r.season != baseline.season) continue;
    if (r.kickoff != null && !baseline.counts(r.kickoff!)) continue;
    play(
      rowOf(r.homeTeamId, r.homeTeam),
      rowOf(r.awayTeamId, r.awayTeam),
      r.homeScore!,
      r.awayScore!,
    );
  }

  final sorted = rows.values.toList()
    ..sort((a, b) {
      final byPoints = b.points.compareTo(a.points);
      if (byPoints != 0) return byPoints;
      final byDiff = (b.gf - b.ga).compareTo(a.gf - a.ga);
      if (byDiff != 0) return byDiff;
      final byGoals = b.gf.compareTo(a.gf);
      if (byGoals != 0) return byGoals;
      final byStart = a.startPosition.compareTo(b.startPosition);
      if (byStart != 0) return byStart;
      return a.name.compareTo(b.name);
    });

  return [
    for (var i = 0; i < sorted.length; i++)
      StandingRow(
        id: sorted[i].id,
        teamId: sorted[i].teamId,
        position: i + 1,
        team: sorted[i].name,
        played: sorted[i].played,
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

class _Acc {
  _Acc(this.teamId, this.name, {required this.isUs})
    : id = '',
      startPosition = 1 << 30;

  _Acc.from(StandingRow r)
    : id = r.id,
      teamId = r.teamId,
      name = r.team,
      isUs = r.isUs,
      startPosition = r.position <= 0 ? 1 << 30 : r.position,
      played = r.played,
      won = r.won,
      drawn = r.drawn,
      lost = r.lost,
      gf = r.goalsFor,
      ga = r.goalsAgainst,
      points = r.points;

  final String id;
  final String teamId;
  final String name;
  final bool isUs;
  final int startPosition;
  var played = 0;
  var won = 0;
  var drawn = 0;
  var lost = 0;
  var gf = 0;
  var ga = 0;
  var points = 0;

  void add(int scored, int conceded) {
    played++;
    gf += scored;
    ga += conceded;
    if (scored > conceded) {
      won++;
      points += 3;
    } else if (scored == conceded) {
      drawn++;
      points += 1;
    } else {
      lost++;
    }
  }
}

/// One of our matches, shown next to the other teams' results of a round.
class OurLeagueMatch implements TeamsResult {
  const OurLeagueMatch(this.match, this.us);

  final FootballMatch match;
  final Team us;

  String get _opponentId => match.opponentId ?? match.opponent;

  @override
  String get roundLabel => match.roundLabel;
  @override
  String get homeTeamId => match.isHome ? us.id : _opponentId;
  @override
  String get homeTeam => match.isHome ? us.name : match.opponent;
  @override
  String get awayTeamId => match.isHome ? _opponentId : us.id;
  @override
  String get awayTeam => match.isHome ? match.opponent : us.name;
  @override
  DateTime? get kickoff => match.kickoff;
  @override
  String? get scoreLabel => match.scoreLabel;

  int? get homeScore => match.isHome ? match.ourScore : match.theirScore;
  int? get awayScore => match.isHome ? match.theirScore : match.ourScore;
}

/// One match between two other teams in the round form (league_results).
/// No score yet = a fixture, it counts once the score is saved.
class LeagueFixtureInput {
  const LeagueFixtureInput({
    required this.homeTeamId,
    required this.awayTeamId,
    this.homeScore,
    this.awayScore,
    this.resultId,
  });

  final String homeTeamId;
  final String awayTeamId;
  final int? homeScore;
  final int? awayScore;

  /// The stored result this row edits, if any.
  final String? resultId;
}

/// A whole league round: every match, saved in one go.
class LeagueRoundInput {
  const LeagueRoundInput({
    required this.season,
    required this.roundLabel,
    required this.date,
    required this.fixtures,
    this.removedResultIds = const [],
  });

  final String season;
  final String roundLabel;
  final DateTime date;
  final List<LeagueFixtureInput> fixtures;

  /// Other-teams results that were taken out of the round.
  final List<String> removedResultIds;
}

/// The number in "8η αγωνιστική" (or "Round 8"), or null.
int? roundNumberOf(String label) {
  final m = RegExp(r'\d+').firstMatch(label);
  return m == null ? null : int.parse(m.group(0)!);
}

/// The matches of one league round after the baseline day: the other teams'
/// results and our own match.
class LeagueRound {
  const LeagueRound({
    required this.label,
    required this.date,
    required this.matches,
  });

  final String label;
  final DateTime? date;

  /// [LeagueResult]s and at most one [OurLeagueMatch].
  final List<TeamsResult> matches;
}

/// The league rounds of [season], latest first: the other teams' results
/// grouped by round, plus our league match of the same round (from Matches).
/// Our matches after [baseline] make a round even without other results.
List<LeagueRound> leagueRoundsOf({
  required String season,
  required LeagueBaseline? baseline,
  required List<Team> teams,
  required Iterable<FootballMatch> matches,
  required Iterable<LeagueResult> results,
}) {
  Team? us;
  for (final t in teams) {
    if (t.isUs) us = t;
  }
  final byLabel = <String, List<TeamsResult>>{};
  for (final r in results) {
    if (r.season != season) continue;
    byLabel.putIfAbsent(r.roundLabel, () => []).add(r);
  }
  final labels = byLabel.keys.toSet();
  if (us != null) {
    for (final m in matches) {
      if (m.competition != Competition.league) continue;
      if (m.season.isNotEmpty && m.season != season) continue;
      final inRound = labels.contains(m.roundLabel);
      if (!inRound && (baseline == null || !baseline.counts(m.kickoff))) {
        continue;
      }
      byLabel.putIfAbsent(m.roundLabel, () => []).add(OurLeagueMatch(m, us));
    }
  }
  final rounds = [
    for (final e in byLabel.entries)
      LeagueRound(
        label: e.key,
        date: e.value
            .map((r) => r.kickoff)
            .whereType<DateTime>()
            .fold<DateTime?>(
              null,
              (min, d) => min == null || d.isBefore(min) ? d : min,
            ),
        matches: e.value,
      ),
  ];
  rounds.sort((a, b) {
    final na = roundNumberOf(a.label);
    final nb = roundNumberOf(b.label);
    if (na != null && nb != null && na != nb) return nb.compareTo(na);
    return (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0));
  });
  return rounds;
}
