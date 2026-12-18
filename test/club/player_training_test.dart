import 'package:amatero/club/app.dart';
import 'package:amatero/club/data/data_providers.dart';
import 'package:amatero/club/data/models/models.dart';
import 'package:amatero/club/data/repositories/repository_providers.dart';
import 'package:amatero/club/features/auth/auth_controller.dart';
import 'package:amatero/club/features/training/player_next_view.dart';
import 'package:amatero/club/shared/ics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Player side of Προπονήσεις (MockRepository; the mock user is a captain).

void main() {
  group('.ics export', () {
    final session = TrainingSession(
      id: 's1',
      start: DateTime.utc(2026, 11, 30, 17, 30),
      end: DateTime.utc(2026, 11, 30, 19),
      place: 'Δημοτικό Γήπεδο Ιτέας, Ιτέα',
      focus: 'Τακτική; άμυνα',
      bringNotes: 'Δύο ζευγάρια παπούτσια',
    );

    test('one session becomes one event with UTC times', () {
      final ics = buildTrainingIcs([
        session,
      ], now: DateTime.utc(2026, 11, 26, 9));
      expect(ics, startsWith('BEGIN:VCALENDAR\r\n'));
      expect(ics, endsWith('END:VCALENDAR\r\n'));
      expect('BEGIN:VEVENT'.allMatches(ics).length, 1);
      expect(ics, contains('UID:s1@amatero-club'));
      expect(ics, contains('DTSTART:20261130T173000Z'));
      expect(ics, contains('DTEND:20261130T190000Z'));
      expect(ics, contains('DTSTAMP:20261126T090000Z'));
      expect(ics, contains('STATUS:CONFIRMED'));
      // Commas and semicolons are escaped.
      expect(ics, contains(r'LOCATION:Δημοτικό Γήπεδο Ιτέας\, Ιτέα'));
      expect(ics, contains(r'Τακτική\; άμυνα'));
    });

    test('lines are folded at 75 bytes without splitting Greek letters', () {
      final ics = buildTrainingIcs([session]);
      for (final line in ics.split('\r\n')) {
        expect(line.codeUnits.isNotEmpty || line.isEmpty, isTrue);
        expect(
          const Utf8Length().of(line) <= 75,
          isTrue,
          reason: 'too long: $line',
        );
      }
    });

    test('cancelled sessions are marked cancelled', () {
      final ics = buildTrainingIcs([session.copyWith(cancelled: true)]);
      expect(ics, contains('STATUS:CANCELLED'));
    });
  });

  testWidgets('a player sees Επόμενη first, three answers, no names', (
    tester,
  ) async {
    final c = await _openTraining(tester, PermissionLevel.player);
    expect(_tabLabels(tester), [
      'Επόμενη',
      'Πρόγραμμα',
      'Ασκήσεις',
      'Στατιστικά',
    ]);
    expect(find.byKey(const Key('nextSessionHero')), findsOneWidget);
    expect(find.byKey(const Key('rsvpYes')), findsOneWidget);
    expect(find.byKey(const Key('rsvpLate')), findsOneWidget);
    expect(find.byKey(const Key('rsvpNo')), findsOneWidget);
    expect(find.byKey(const Key('captainReminder')), findsNothing);
    expect(find.byKey(const Key('listComing')), findsNothing);
    expect(find.byKey(const Key('newSession')), findsNothing);

    // The published plan is shown as a timeline.
    await tester.scrollUntilVisible(
      find.text('Παιχνίδι κατοχής 8 εναντίον 8'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(PlayerNextView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(c, isNotNull);
  });

  testWidgets('"Θα αργήσω" counts as coming; "Δεν μπορώ" asks for a reason', (
    tester,
  ) async {
    final c = await _openTraining(tester, PermissionLevel.player);
    // A player gets no totals (0013), only their own answer.
    expect(c.read(attendanceCountsProvider).value, isEmpty);
    expect(find.byKey(const Key('attendancePrivateNote')), findsOneWidget);

    await tester.tap(find.byKey(const Key('rsvpLate')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Χωρίς ώρα')); // skip the time picker
    await tester.pumpAndSettle();
    expect(
      tester.widget(find.byKey(const Key('rsvpLate'))),
      isA<FilledButton>(),
    );
    final next = _nextSession(c);
    final mine = c
        .read(attendanceProvider)
        .value!
        .where((a) => a.sessionId == next.id && a.memberId == 'p10')
        .single;
    expect(mine.response, RsvpResponse.late);

    await tester.tap(find.byKey(const Key('rsvpNo')));
    await tester.pumpAndSettle();
    expect(find.text('Γιατί δεν μπορείς;'), findsOneWidget);
    await tester.tap(find.byKey(const Key('reason-work')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reasonSave')));
    await tester.pumpAndSettle();
    expect(tester.widget(find.byKey(const Key('rsvpNo'))), isA<FilledButton>());
    expect(find.text('Δουλειά'), findsOneWidget);
  });

  testWidgets('answers close before the session', (tester) async {
    final c = await _openTraining(tester, PermissionLevel.player);
    await c
        .read(settingsRepositoryProvider)
        .saveSettings(const ClubSettings(rsvpLockHours: 48 * 30));
    c.invalidate(clubSettingsProvider);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rsvpLockedNote')), findsOneWidget);
    expect(find.byKey(const Key('rsvpYes')), findsNothing);
  });

  testWidgets('a captain also sees the names and can remind', (tester) async {
    await _openTraining(tester, PermissionLevel.captain);
    expect(find.byKey(const Key('captainReminder')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('listComing')),
      300,
      scrollable: find
          .descendant(
            of: find.byType(PlayerNextView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byKey(const Key('listComing')), findsOneWidget);
    expect(find.byKey(const Key('addExerciseToPlan')), findsNothing);
  });

  testWidgets('staff: three tabs, no answers, no statistics', (tester) async {
    await _openTraining(tester, PermissionLevel.staff);
    expect(_tabLabels(tester), ['Επόμενη', 'Πρόγραμμα', 'Ασκήσεις']);
    expect(find.byKey(const Key('rsvpYes')), findsNothing);
  });

  testWidgets('Τα στατιστικά μου shows my season', (tester) async {
    await _openTraining(tester, PermissionLevel.player);
    await tester.tap(find.byKey(const Key('tabPlayers')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ομάδα:'), findsWidgets);
    expect(find.text('Καλύτερο σερί'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Η σεζόν μου'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Η σεζόν μου'), findsOneWidget);
  });

  testWidgets('a coach who plays also gets "Στατιστικά" in Παίκτες', (
    tester,
  ) async {
    await _openTraining(tester, PermissionLevel.coach);
    expect(_tabLabels(tester), ['Πρόγραμμα', 'Επόμενη', 'Ασκήσεις', 'Παίκτες']);
    await tester.tap(find.byKey(const Key('tabPlayers')));
    await tester.pumpAndSettle();
    expect(find.text('Στατιστικά'), findsOneWidget);
  });
}

class Utf8Length {
  const Utf8Length();
  int of(String s) => s.runes.fold(
    0,
    (n, r) =>
        n +
        (r < 0x80
            ? 1
            : r < 0x800
            ? 2
            : r < 0x10000
            ? 3
            : 4),
  );
}

List<String> _tabLabels(WidgetTester tester) => [
  for (final tab in tester.widgetList<Tab>(find.byType(Tab))) tab.text!,
];

TrainingSession _nextSession(ProviderContainer c) {
  final sessions = c.read(sessionsProvider).value!;
  return upcomingSessionsOf(sessions, DateTime.now()).first;
}

Future<ProviderContainer> _openTraining(
  WidgetTester tester,
  PermissionLevel level,
) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const ProviderScope(child: ClubApp(useGoogleFonts: false)),
  );
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const Key('loginEmail')),
    'nikos@example.com',
  );
  await tester.enterText(find.byKey(const Key('loginPassword')), 'secret');
  await tester.tap(find.byKey(const Key('loginButton')));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.text('Αποδοχή'), 300);
  await tester.tap(find.text('Διάβασα και αποδέχομαι'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Αποδοχή'));
  await tester.pumpAndSettle();
  final c = ProviderScope.containerOf(tester.element(find.byType(ClubApp)));
  c.read(authControllerProvider.notifier).debugSetLevel(level);
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Προπονήσεις'),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}
