import 'package:amatero/club/features/team/squad_player_card.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Greek capitals drop the accents', () {
    expect(greekCaps('Ύψος'), 'ΥΨΟΣ');
    expect(greekCaps('Καλό πόδι'), 'ΚΑΛΟ ΠΟΔΙ');
    expect(greekCaps('Αντώνης Σταύρου'), 'ΑΝΤΩΝΗΣ ΣΤΑΥΡΟΥ');
    expect(greekCaps('Preferred foot'), 'PREFERRED FOOT');
  });
}
