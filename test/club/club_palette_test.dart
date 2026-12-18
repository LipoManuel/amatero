import 'package:amatero/club/core/club_context.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('main colour first, second as accent', () {
    final p = ClubPalette.fromText('Κόκκινο-μαύρο')!;
    expect(p.primary, const Color(0xFFC8102E));
    expect(p.accent, const Color(0xFF111111));
  });

  test('a light main colour swaps with a dark second one', () {
    final p = ClubPalette.fromText('Κίτρινο-μαύρο')!;
    expect(p.primary, const Color(0xFF111111));
    expect(p.accent, const Color(0xFFF2C200));
  });

  test('white is never the accent', () {
    final p = ClubPalette.fromText('Μπλε-λευκό')!;
    expect(p.primary, const Color(0xFF0033A0));
    expect(p.accent, p.primary);
  });

  test('light colours alone are darkened for white text', () {
    final p = ClubPalette.fromText('Γαλάζιο-λευκό')!;
    expect(p.primary.computeLuminance(), lessThan(0.35));
  });

  test('options: club default first, then kit colours and dark shades', () {
    final names = ClubPalette.options('Κόκκινο-μαύρο').map((o) => o.name);
    expect(names, ['Κόκκινο', 'Σκούρο κόκκινο', 'Μαύρο']);
  });

  test('options never put a light colour behind white text', () {
    final names = ClubPalette.options('Κίτρινο-μαύρο').map((o) => o.name);
    expect(names, ['Μαύρο']);
    expect(ClubPalette.options('Μπλε-λευκό').map((o) => o.name), [
      'Μπλε',
      'Σκούρο μπλε',
    ]);
  });

  test('the member choice is used only when it is a club colour', () {
    currentClub.value = const ClubInfo(
      id: 'c',
      name: 'Α.Ο. Δοκιμή',
      unionId: 'u',
      colors: 'Κόκκινο-μαύρο',
      appColor: '111111',
    );
    expect(ClubPalette.current.name, 'Μαύρο');
    currentClub.value = currentClub.value!.withAppColor('00FF00');
    expect(ClubPalette.current.name, 'Κόκκινο');
    currentClub.value = null;
  });

  test('unknown text keeps the default', () {
    expect(ClubPalette.fromText('—'), isNull);
    expect(ClubPalette.fromText(null), isNull);
  });
}
