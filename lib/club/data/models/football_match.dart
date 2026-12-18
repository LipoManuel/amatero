import 'lineup.dart';

enum Competition { league, cup }

/// The three phases of the cup (migration 0010):
/// A and B are league phases with a table, then the Final 4.
enum CupPhase {
  phaseA('phase_a'),
  phaseB('phase_b'),
  finalFour('final_four');

  const CupPhase(this.db);

  /// The value stored in the database.
  final String db;

  static CupPhase? fromDb(Object? value) {
    for (final p in values) {
      if (p.db == value) return p;
    }
    return null;
  }

  /// Phases A and B are one league (everyone plays everyone once);
  /// the Final 4 is knock-out.
  bool get isLeaguePhase => this != finalFour;
}

/// How many teams of the cup league phase reach the Final 4 (one more team
/// is already in).
const finalFourQualifiers = 3;

enum MatchResult { win, draw, loss }

/// A match of our team. Named FootballMatch to avoid clashing with
/// dart:core's `Match`.
class FootballMatch {
  const FootballMatch({
    required this.id,
    required this.competition,
    required this.roundLabel,
    required this.isHome,
    required this.opponent,
    required this.kickoff,
    required this.venue,
    this.meetTime,
    this.ourScore,
    this.theirScore,
    this.opponentId,
    this.season = '',
    this.squadPublished = false,
    this.cupPhase,
  });

  final String id;
  final Competition competition;

  /// Only for cup matches. Null in old data means phase A.
  final CupPhase? cupPhase;
  final String roundLabel;
  final bool isHome;
  final String opponent;
  final DateTime kickoff;
  final String venue;
  final DateTime? meetTime;
  final int? ourScore;
  final int? theirScore;

  /// teams.id of the opponent (null in old mock data).
  final String? opponentId;
  final String season;

  /// Players see the squad only once it is published.
  final bool squadPublished;

  bool get isPlayed => ourScore != null && theirScore != null;

  MatchResult? get result {
    if (!isPlayed) return null;
    if (ourScore! > theirScore!) return MatchResult.win;
    if (ourScore! < theirScore!) return MatchResult.loss;
    return MatchResult.draw;
  }

  FootballMatch withScore(int? our, int? their) =>
      _copy(our: our, their: their);

  FootballMatch withSquadPublished(bool published) =>
      _copy(our: ourScore, their: theirScore, published: published);

  FootballMatch _copy({int? our, int? their, bool? published}) => FootballMatch(
    id: id,
    competition: competition,
    roundLabel: roundLabel,
    isHome: isHome,
    opponent: opponent,
    kickoff: kickoff,
    venue: venue,
    meetTime: meetTime,
    ourScore: our,
    theirScore: their,
    opponentId: opponentId,
    season: season,
    squadPublished: published ?? squadPublished,
    cupPhase: cupPhase,
  );

  /// Score in home–away order, e.g. "2 – 1".
  String? get scoreLabel {
    if (!isPlayed) return null;
    return isHome ? '$ourScore – $theirScore' : '$theirScore – $ourScore';
  }
}

class SquadCall {
  const SquadCall({
    required this.matchId,
    required this.memberIds,
    this.published = false,
    this.playedIds = const {},
    this.formation,
    this.lineup = const {},
  });

  final String matchId;
  final Set<String> memberIds;
  final bool published;

  /// Squad members who actually played (appearances).
  final Set<String> playedIds;

  /// "4-3-1-2", or null before the coach picks the starting eleven.
  final String? formation;

  /// The starting eleven: memberId → spot on the pitch (migration 0009).
  /// Everyone else in [memberIds] is a substitute.
  final Map<String, LineupSpot> lineup;

  bool get hasLineup => lineup.isNotEmpty;

  /// Squad members who don't start, in no particular order.
  Iterable<String> get substituteIds =>
      memberIds.where((id) => !lineup.containsKey(id));

  SquadCall copyWith({
    Set<String>? memberIds,
    bool? published,
    Set<String>? playedIds,
    String? Function()? formation,
    Map<String, LineupSpot>? lineup,
  }) {
    final ids = memberIds ?? this.memberIds;
    return SquadCall(
      matchId: matchId,
      memberIds: ids,
      published: published ?? this.published,
      playedIds: (playedIds ?? this.playedIds).intersection(ids),
      formation: formation != null ? formation() : this.formation,
      lineup: {
        for (final e in (lineup ?? this.lineup).entries)
          if (ids.contains(e.key)) e.key: e.value,
      },
    );
  }
}

enum CardType { yellow, red }

class CardRecord {
  const CardRecord({
    required this.id,
    required this.memberId,
    required this.matchId,
    required this.minute,
    required this.type,
    required this.reason,
    this.note,
  });

  final String id;
  final String memberId;
  final String matchId;
  final int minute;
  final CardType type;
  final String reason;
  final String? note;

  CardRecord withId(String newId) => CardRecord(
    id: newId,
    memberId: memberId,
    matchId: matchId,
    minute: minute,
    type: type,
    reason: reason,
    note: note,
  );
}

class StandingRow {
  const StandingRow({
    this.id = '',
    this.teamId = '',
    required this.position,
    required this.team,
    required this.played,
    required this.won,
    required this.drawn,
    required this.lost,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.points,
    this.isUs = false,
  });

  final String id;
  final String teamId;
  final int position;
  final String team;
  final int played;
  final int won;
  final int drawn;
  final int lost;
  final int goalsFor;
  final int goalsAgainst;
  final int points;
  final bool isUs;

  int get goalDifference => goalsFor - goalsAgainst;

  /// False when only played + points are known (e.g. a table typed in from
  /// the federation's site): wins, draws and losses are then shown as «–».
  bool get hasBreakdown => won + drawn + lost == played;

  StandingRow copyWith({String? id, String? team, bool? isUs}) => StandingRow(
    id: id ?? this.id,
    teamId: teamId,
    position: position,
    team: team ?? this.team,
    played: played,
    won: won,
    drawn: drawn,
    lost: lost,
    goalsFor: goalsFor,
    goalsAgainst: goalsAgainst,
    points: points,
    isUs: isUs ?? this.isUs,
  );
}
