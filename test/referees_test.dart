import 'package:amatero/data/repo.dart';
import 'package:flutter_test/flutter_test.dart';

AdminMatch m(String id, String h, String a, DateTime? k) => AdminMatch.fromJson({
      'id': id, 'matchday': 1, 'stage': 'league', 'home_club_id': h, 'away_club_id': a,
      'home': {'name': h}, 'away': {'name': a}, 'home_score': null, 'away_score': null,
      'kickoff': k?.toIso8601String(), 'status': 'scheduled',
    });

void main() {
  final sun = DateTime(2026, 12, 20, 15);
  final refs = [for (var i = 1; i <= 8; i++) 'r$i'];

  test('πλήρεις τριάδες, κανείς δύο φορές την ίδια μέρα', () {
    final round = [for (var i = 0; i < 2; i++) m('m$i', 'h$i', 'a$i', sun)];
    final s = suggestCrews(round: round, current: {}, referees: refs, history: []);
    final all = [for (final c in s.values) ...c];
    expect(all.length, 6);
    expect(all.contains(null), isFalse);
    expect(all.toSet().length, 6);
  });

  test('με 8 διαιτητές και 3 αγώνες την ίδια μέρα, ο τρίτος μένει με 2', () {
    final round = [for (var i = 0; i < 3; i++) m('m$i', 'h$i', 'a$i', sun)];
    final s = suggestCrews(round: round, current: {}, referees: refs, history: []);
    expect([for (final c in s.values) c[0]].contains(null), isFalse); // κεντρικοί πρώτα
    expect([for (final c in s.values) ...c].whereType<String>().length, 8);
  });

  test('δεν δίνει όποιον έχει αγώνα την ίδια μέρα σε άλλη κατηγορία', () {
    final s = suggestCrews(round: [m('m1', 'h', 'a', sun)], current: {}, referees: ['r1', 'r2', 'r3', 'r4'], history: [
      RefAssignment('o1', 'r1', 'x', 'y', DateTime(2026, 12, 20, 11)),
    ]);
    expect(s['m1']!.contains('r1'), isFalse);
    expect(s['m1']!.contains(null), isFalse);
  });

  test('εναλλάσσει τον κεντρικό και αποφεύγει τις ίδιες ομάδες', () {
    final s = suggestCrews(round: [m('m1', 'h', 'a', sun)], current: {}, referees: ['r1', 'r2', 'r3', 'r4'], history: [
      RefAssignment('o1', 'r1', 'p', 'q', DateTime(2026, 12, 6)),
      RefAssignment('o2', 'r2', 'h', 'q', DateTime(2026, 12, 6), role: 1),
      RefAssignment('o3', 'r3', 'p', 'z', DateTime(2026, 12, 6), role: 2),
    ]);
    expect(s['m1']![0], 'r4');
    expect(s['m1']!.contains('r2'), isFalse);
  });

  test('κρατά όσους έχουν ήδη οριστεί', () {
    final s = suggestCrews(round: [m('m1', 'h', 'a', sun)], current: {'m1': ['r5', null, null]}, referees: refs, history: []);
    expect(s['m1']![0], 'r5');
    expect(s['m1']!.contains(null), isFalse);
  });
}
