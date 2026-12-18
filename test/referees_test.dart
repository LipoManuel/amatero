import 'package:amatero/data/repo.dart';
import 'package:flutter_test/flutter_test.dart';

AdminMatch m(String id, String h, String a, DateTime? k) => AdminMatch.fromJson({
      'id': id, 'matchday': 1, 'stage': 'league', 'home_club_id': h, 'away_club_id': a,
      'home': {'name': h}, 'away': {'name': a}, 'home_score': null, 'away_score': null,
      'kickoff': k?.toIso8601String(), 'status': 'scheduled',
    });

void main() {
  final sun = DateTime(2026, 12, 20, 15);
  test('ένας αγώνας ανά διαιτητή ανά μέρα και ισοκατανομή', () {
    final round = [for (var i = 0; i < 5; i++) m('m$i', 'h$i', 'a$i', sun)];
    final s = suggestReferees(round: round, current: {}, referees: ['r1', 'r2', 'r3', 'r4', 'r5', 'r6'], history: [
      RefAssignment('x1', 'r1', 'q', 'w', DateTime(2026, 12, 13)),
      RefAssignment('x2', 'r1', 'q', 'w', DateTime(2026, 12, 6)),
    ]);
    expect(s.length, 5);
    expect(s.values.toSet().length, 5);
    expect(s.values.contains('r1'), isFalse); // ο πιο φορτωμένος μένει έξω
  });
  test('δεν δίνει διαιτητή που σφυρίζει άλλο αγώνα την ίδια μέρα', () {
    final s = suggestReferees(round: [m('m1', 'h', 'a', sun)], current: {}, referees: ['r1', 'r2'], history: [
      RefAssignment('o1', 'r2', 'x', 'y', DateTime(2026, 12, 20, 11)),
      RefAssignment('o2', 'r1', 'x', 'y', DateTime(2026, 12, 6)),
      RefAssignment('o3', 'r1', 'x', 'y', DateTime(2026, 12, 7)),
    ]);
    expect(s['m1'], 'r1');
  });
  test('αποφεύγει τις ίδιες ομάδες', () {
    final s = suggestReferees(round: [m('m1', 'h', 'a', sun)], current: {}, referees: ['r1', 'r2'], history: [
      RefAssignment('o1', 'r1', 'h', 'z', DateTime(2026, 12, 6)),
      RefAssignment('o2', 'r2', 'p', 'q', DateTime(2026, 12, 6)),
    ]);
    expect(s['m1'], 'r2');
  });
  test('λιγότεροι διαιτητές από αγώνες: μένουν κενά', () {
    final round = [for (var i = 0; i < 3; i++) m('m$i', 'h$i', 'a$i', sun)];
    final s = suggestReferees(round: round, current: {'m0': 'r1'}, referees: ['r1', 'r2'], history: []);
    expect(s, {'m1': 'r2'});
  });
}
