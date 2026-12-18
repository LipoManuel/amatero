import 'package:amatero/club/app.dart';
import 'package:amatero/club/data/data_providers.dart';
import 'package:amatero/club/data/models/models.dart';
import 'package:amatero/club/data/repositories/mock_repository.dart';
import 'package:amatero/club/data/repositories/repositories.dart';
import 'package:amatero/club/data/repositories/repository_providers.dart';
import 'package:amatero/club/features/auth/auth_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Match answers (migration 0013): players answer for the next match until
// 3 hours before kickoff; only admin, coach and captain see who is coming,
// for matches and for trainings. (MockRepository; the mock user is p10.)

void main() {
  group('helpers', () {
    test('answers close 3 hours before kickoff by default', () {
      const settings = ClubSettings();
      final kickoff = DateTime(2026, 12, 13, 15);
      expect(settings.matchRsvpLockHours, 3);
      expect(
        settings.isMatchLocked(kickoff, now: DateTime(2026, 12, 13, 11, 59)),
        isFalse,
      );
      expect(
        settings.isMatchLocked(kickoff, now: DateTime(2026, 12, 13, 12, 1)),
        isTrue,
      );
    });

    test('summarizeMatch counts only players of that match', () {
      const rows = [
        MatchAttendance(
          matchId: 'm1',
          memberId: 'a',
          response: RsvpResponse.yes,
        ),
        MatchAttendance(
          matchId: 'm1',
          memberId: 'b',
          response: RsvpResponse.no,
        ),
        MatchAttendance(
          matchId: 'm2',
          memberId: 'c',
          response: RsvpResponse.yes,
        ),
        // Staff/coach rows are not counted.
        MatchAttendance(
          matchId: 'm1',
          memberId: 'x',
          response: RsvpResponse.yes,
        ),
      ];
      final s = summarizeMatch('m1', ['a', 'b', 'c', 'd'], rows);
      expect((s.yes, s.no, s.none), (1, 1, 2));
    });

    test('a player cannot answer once answers are closed', () async {
      final repo = MockRepository(DateTime.now());
      await repo.signIn(email: 'nikos@example.com', password: 'x');
      final match = (await repo.fetchMatches())
          .where((m) => m.kickoff.isAfter(DateTime.now()))
          .first;
      await repo.saveSettings(
        const ClubSettings(rsvpLockHours: 0, matchRsvpLockHours: 24 * 365),
      );
      expect(
        () => repo.setMatchResponse(
          matchId: match.id,
          memberId: 'p10',
          response: RsvpResponse.yes,
        ),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'match_rsvp_locked'),
        ),
      );
    });
  });

  testWidgets('a player answers for the match but sees no names or totals', (
    tester,
  ) async {
    final c = await _openMatches(tester, PermissionLevel.player);
    expect(find.byKey(const Key('matchRsvpCard')), findsOneWidget);
    expect(find.byKey(const Key('matchRsvpYes')), findsOneWidget);
    expect(find.byKey(const Key('matchRsvpNo')), findsOneWidget);
    expect(find.textContaining('Απάντησε έως'), findsOneWidget);
    expect(find.byKey(const Key('attendancePrivateNote')), findsOneWidget);
    expect(find.byKey(const Key('matchNamesToggle')), findsNothing);
    expect(find.textContaining('δεν απάντησαν'), findsNothing);

    await tester.tap(find.byKey(const Key('matchRsvpYes')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('matchRsvpYes')),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      ),
      findsOneWidget,
    );
    final next = nextMatchOf(c.read(matchesProvider).value!)!;
    expect(
      matchResponseOf(next.id, 'p10', c.read(matchAttendanceProvider).value!),
      RsvpResponse.yes,
    );

    // Tapping the chosen answer clears it.
    await tester.tap(find.byKey(const Key('matchRsvpYes')));
    await tester.pumpAndSettle();
    expect(
      matchResponseOf(next.id, 'p10', c.read(matchAttendanceProvider).value!),
      RsvpResponse.none,
    );
  });

  testWidgets('Home shows my match answer and hides training totals', (
    tester,
  ) async {
    final c = await _openMatches(tester, PermissionLevel.player);
    await tester.tap(find.byKey(const Key('matchRsvpNo')));
    await tester.pumpAndSettle();
    await _openTab(tester, 'Αρχική');
    expect(find.byKey(const Key('homeMatchAnswer')), findsOneWidget);
    expect(find.text('Η απάντησή σου: Δεν έρχομαι'), findsOneWidget);
    // No "X έρχονται · Y όχι · Z δεν απάντησαν" for a player.
    expect(find.textContaining('δεν απάντησαν'), findsNothing);
    expect(c.read(attendanceCountsProvider).value, isEmpty);
  });

  testWidgets('answers close 3 hours before kickoff', (tester) async {
    final c = await _openMatches(tester, PermissionLevel.player);
    await c
        .read(settingsRepositoryProvider)
        .saveSettings(
          const ClubSettings(rsvpLockHours: 0, matchRsvpLockHours: 24 * 365),
        );
    c.invalidate(clubSettingsProvider);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('matchRsvpLockedNote')), findsOneWidget);
    expect(find.byKey(const Key('matchRsvpYes')), findsNothing);
  });

  for (final level in [
    PermissionLevel.captain,
    PermissionLevel.coach,
    PermissionLevel.admin,
  ]) {
    testWidgets('${level.name} sees totals and who is coming', (tester) async {
      await _openMatches(tester, level);
      expect(find.byKey(const Key('attendancePrivateNote')), findsNothing);
      expect(find.textContaining('δεν απάντησαν'), findsOneWidget);
      final toggle = find.byKey(const Key('matchNamesToggle'));
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('matchListComing')), findsOneWidget);
      expect(find.byKey(const Key('matchListNotComing')), findsOneWidget);
      expect(find.byKey(const Key('matchListNoReply')), findsOneWidget);
    });
  }

  testWidgets('staff neither answer nor see answers', (tester) async {
    await _openMatches(tester, PermissionLevel.staff);
    expect(find.byKey(const Key('matchRsvpCard')), findsNothing);
  });
}

Future<void> _openTab(WidgetTester tester, String label) async {
  final tab = find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );
  await tester.ensureVisible(tab);
  await tester.pumpAndSettle();
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

Future<ProviderContainer> _openMatches(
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
  await _openTab(tester, 'Αγώνες');
  return c;
}
