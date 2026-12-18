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

  test('unknown text keeps the default', () {
    expect(ClubPalette.fromText('—'), isNull);
    expect(ClubPalette.fromText(null), isNull);
  });
}
