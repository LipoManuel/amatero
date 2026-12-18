import 'package:amatero/club/app.dart';
import 'package:amatero/club/data/models/member.dart';
import 'package:amatero/club/data/models/planning.dart';
import 'package:amatero/club/features/auth/auth_controller.dart';
import 'package:amatero/club/features/training/player_next_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Coach mode in Προπονήσεις, on the MockRepository.

void main() {
  test('YouTube links: ids are extracted, other links are refused', () {
    expect(
      youtubeIdOf('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
      'dQw4w9WgXcQ',
    );
    expect(youtubeIdOf('https://youtu.be/dQw4w9WgXcQ?t=10'), 'dQw4w9WgXcQ');
    expect(
      youtubeIdOf('https://m.youtube.com/shorts/dQw4w9WgXcQ'),
      'dQw4w9WgXcQ',
    );
    expect(youtubeIdOf('https://vimeo.com/123'), isNull);
    expect(youtubeIdOf('not a link'), isNull);
    expect(youtubeIdOf('https://www.youtube.com/watch?v=short'), isNull);
  });

  test('exercises know whether the expected turnout fits', () {
    const e = Exercise(
      id: 'x',
      name: 'x',
      category: ExerciseCategory.tactics,
      minPlayers: 16,
      maxPlayers: 18,
    );
    expect(e.fits(12), isFalse);
    expect(e.fits(16), isTrue);
    expect(e.fits(19), isFalse);
  });

  testWidgets('players see the four tabs read-only', (tester) async {
    await _startAndOpenTraining(tester);
    for (final key in [
      'tabSchedule',
      'tabNext',
      'tabExercises',
      'tabPlayers',
    ]) {
      expect(find.byKey(Key(key)), findsOneWidget, reason: key);
    }
    expect(find.text('Στατιστικά'), findsOneWidget);
    // No editing in the schedule…
    expect(find.byKey(const Key('newSession')), findsNothing);
    expect(find.byKey(const Key('weeklyTemplates')), findsNothing);
    expect(find.byIcon(Icons.more_vert), findsNothing);

    // …the next session shows the published plan, without editing.
    await _openSubTab(tester, 'tabNext');
    expect(find.byKey(const Key('addExerciseToPlan')), findsNothing);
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

    // …the library has no add button.
    await _openSubTab(tester, 'tabExercises');
    expect(find.text('Rondo 5 εναντίον 2'), findsOneWidget);
    expect(find.byKey(const Key('newExercise')), findsNothing);

    // …and the last tab is only their own numbers.
    await _openSubTab(tester, 'tabPlayers');
    expect(find.byKey(const Key('sendReminder')), findsNothing);
    expect(find.text('Σερί παρουσιών'), findsOneWidget);
  });

  testWidgets('coaches get the editing tools and the fit warnings', (
    tester,
  ) async {
    final container = await _startAndOpenTraining(tester);
    container
        .read(authControllerProvider.notifier)
        .debugSetLevel(PermissionLevel.coach);
    await tester.pumpAndSettle();

    expect(find.text('Παίκτες'), findsWidgets);
    expect(find.byKey(const Key('newSession')), findsOneWidget);
    expect(find.byKey(const Key('weeklyTemplates')), findsOneWidget);

    await _openSubTab(tester, 'tabNext');
    expect(find.byKey(const Key('addExerciseToPlan')), findsOneWidget);
    expect(find.byKey(const Key('publishPlan')), findsOneWidget);
    // The 16–18 player exercise doesn't fit the expected turnout, and a
    // fitting alternative from the same category is offered.
    expect(find.textContaining('Χρειάζεται 16+'), findsOneWidget);
    expect(find.text('Παιχνίδι κατοχής σε μικρό χώρο'), findsOneWidget);

    await _openSubTab(tester, 'tabExercises');
    expect(find.byKey(const Key('newExercise')), findsOneWidget);

    await _openSubTab(tester, 'tabPlayers');
    expect(find.byKey(const Key('sendReminder')), findsOneWidget);
    expect(find.text('Έρχονται'), findsOneWidget);
  });

  testWidgets('a coach creates the weekly schedule', (tester) async {
    final container = await _startAndOpenTraining(tester);
    container
        .read(authControllerProvider.notifier)
        .debugSetLevel(PermissionLevel.coach);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('weeklyTemplates')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Δεν έχεις ορίσει σταθερές προπονήσεις'),
      findsOneWidget,
    );
    await tester.tap(find.text('Νέα σταθερή προπόνηση'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Αποθήκευση'));
    await tester.pumpAndSettle();
    expect(find.textContaining('19:30–21:00'), findsOneWidget);
  });
}

Future<ProviderContainer> _startAndOpenTraining(WidgetTester tester) async {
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
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Προπονήσεις'),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(ClubApp)));
}

Future<void> _openSubTab(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}
