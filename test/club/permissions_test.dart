import 'package:amatero/club/core/permissions/permissions.dart';
import 'package:amatero/club/data/models/member.dart';
import 'package:flutter_test/flutter_test.dart';

Member _member(PermissionLevel level, {int? shirtNumber}) => Member(
  id: level.name,
  fullName: 'Test',
  title: '',
  permissionLevel: level,
  shirtNumber: shirtNumber,
);

void main() {
  group('a playing member is defined by the shirt number, not the level', () {
    for (final level in [
      PermissionLevel.admin,
      PermissionLevel.coach,
      PermissionLevel.captain,
      PermissionLevel.player,
    ]) {
      test('${level.name} with a shirt number counts and can RSVP', () {
        final m = _member(level, shirtNumber: 10);
        expect(m.isPlayer, isTrue);
        expect(countsInAttendance(m), isTrue);
        expect(m.can(AppAction.rsvp), isTrue);
      });

      test('${level.name} without a shirt number does not count', () {
        expect(countsInAttendance(_member(level)), isFalse);
      });
    }

    test('staff never count, even with a number', () {
      expect(
        countsInAttendance(_member(PermissionLevel.staff, shirtNumber: 99)),
        isFalse,
      );
    });

    test('an admin who plays keeps every admin right', () {
      final m = _member(PermissionLevel.admin, shirtNumber: 10);
      for (final action in AppAction.values) {
        expect(m.can(action), isTrue, reason: action.name);
      }
    });
  });
}
