import 'package:flutter_test/flutter_test.dart';
import 'package:amatero/data/repo.dart';

typedef R = (String name, int pts, int gd, int gf);

List<String> order(List<R> rows, List<(String, String, int, int)> results, String rule) => sortStandings<R>(
      rows,
      key: (r) => r.$1,
      name: (r) => r.$1,
      pts: (r) => r.$2,
      gd: (r) => r.$3,
      gf: (r) => r.$4,
      results: results,
      tiebreak: rule,
    ).map((r) => r.$1).toList();

void main() {
  // Α και Β ισόβαθμοι. Το Β έχει καλύτερη γενική διαφορά, το Α κέρδισε το μεταξύ τους.
  final rows = <R>[('Α', 30, 5, 20), ('Β', 30, 12, 25), ('Γ', 40, 20, 30)];
  final results = [('Α', 'Β', 2, 1), ('Β', 'Α', 0, 0)];

  test('μεταξύ τους αγώνες πρώτα', () {
    expect(order(rows, results, 'h2h'), ['Γ', 'Α', 'Β']);
  });

  test('γενική διαφορά πρώτα', () {
    expect(order(rows, results, 'gd'), ['Γ', 'Β', 'Α']);
  });

  test('τριπλή ισοβαθμία με μίνι βαθμολογία', () {
    final r3 = <R>[('Α', 10, 0, 5), ('Β', 10, 0, 5), ('Γ', 10, 0, 5)];
    final res = [('Α', 'Β', 1, 0), ('Β', 'Γ', 1, 0), ('Γ', 'Α', 3, 0)];
    // μίνι: Α 3β (-2), Β 3β (0), Γ 3β (+2) -> Γ, Β, Α
    expect(order(r3, res, 'h2h'), ['Γ', 'Β', 'Α']);
  });

  test('ζώνες', () {
    final z = TableZones.fromSettings({'promote_count': 2, 'relegate_count': 2, 'barrage_positions': [3]});
    expect([for (var i = 0; i < 10; i++) z.zoneAt(i, 10)], ['up', 'up', 'barrage', null, null, null, null, null, 'down', 'down']);
  });
}
