import 'package:amatero/club/data/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const us = Team(id: 'us', name: 'Αστέρας Ιτέας', isUs: true);

  FootballMatch ours(
    String id,
    CupPhase phase,
    String opponent, {
    required bool home,
    int? our,
    int? their,
  }) => FootballMatch(
    id: id,
    competition: Competition.cup,
    cupPhase: phase,
    roundLabel: 'x',
    isHome: home,
    opponent: opponent,
    opponentId: opponent,
    kickoff: DateTime(2026, 11, 1),
    venue: '',
    ourScore: our,
    theirScore: their,
  );

  CupResult other(
    String id,
    CupPhase phase,
    String home,
    String away, [
    int? hs,
    int? as,
  ]) => CupResult(
    id: id,
    season: '2026-27',
    phase: phase,
    roundLabel: 'x',
    homeTeamId: home,
    homeTeam: home,
    awayTeamId: away,
    awayTeam: away,
    homeScore: hs,
    awayScore: as,
  );

  test('phases A and B make one table; the Final 4 does not count', () {
    final table = computeCupTable(
      us: us,
      ourMatches: [
        ours('1', CupPhase.phaseA, 'B', home: true, our: 2, their: 0),
        ours('2', CupPhase.phaseB, 'C', home: false, our: 1, their: 1),
        ours('3', CupPhase.finalFour, 'D', home: true, our: 0, their: 5),
        ours('4', CupPhase.phaseB, 'D', home: true), // not played yet
      ],
      others: [
        other('a', CupPhase.phaseA, 'C', 'D', 3, 0),
        other('b', CupPhase.phaseB, 'B', 'D', 1, 0),
        other('c', CupPhase.finalFour, 'B', 'C', 9, 0),
      ],
    );

    // C and us both have 4 points; C has the better goal difference.
    expect(table.map((r) => r.team), ['C', 'Αστέρας Ιτέας', 'B', 'D']);
    final ourRow = table[1];
    expect(ourRow.isUs, isTrue);
    expect(ourRow.played, 2);
    expect(ourRow.points, 4);
    expect(ourRow.goalsFor, 3);
    expect(ourRow.goalsAgainst, 1);
    expect(table.first.goalDifference, 3);
    expect(table.last.played, 2);
    expect(table.last.points, 0);
    expect(table.map((r) => r.position), [1, 2, 3, 4]);
  });

  test('ties go by goal difference, then goals for', () {
    final table = computeCupTable(
      us: us,
      ourMatches: const [],
      others: [
        other('a', CupPhase.phaseA, 'X', 'Y', 1, 0),
        other('b', CupPhase.phaseA, 'Z', 'W', 3, 2),
      ],
    );
    expect(table.map((r) => r.team), ['Z', 'X', 'W', 'Y']);
  });
}
