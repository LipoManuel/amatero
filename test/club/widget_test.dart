import 'package:amatero/club/app.dart';
import 'package:amatero/club/data/repositories/mock_repository.dart';
import 'package:amatero/club/data/repositories/repository_providers.dart';
import 'package:amatero/club/features/auth/auth_controller.dart';
import 'package:amatero/club/features/matches/cup_view.dart';
import 'package:amatero/club/features/player/player_profile_edit_screen.dart';
import 'package:amatero/club/features/rules/rules_screen.dart';
import 'package:amatero/club/features/team/member_tiles.dart';
import 'package:amatero/club/features/team/squad_player_card.dart';
import 'package:amatero/club/features/team/team_screen.dart';
import 'package:amatero/club/shared/widgets/team_crest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// These tests run on the MockRepository (no env.json in tests).

void main() {
  testWidgets('logging in shows the next match and next training cards', (
    tester,
  ) async {
    await _startApp(tester);

    // Logged out: the login screen is shown.
    expect(find.text('Σύνδεση'), findsOneWidget);
    expect(find.text('Ιδρ. 1936'), findsOneWidget);

    await _logInAndAcceptRules(tester);

    // Home with both cards.
    expect(find.text('Γεια σου, Νίκος · Αρχηγός'), findsOneWidget);
    expect(find.byKey(const Key('nextMatchCard')), findsOneWidget);
    expect(find.byKey(const Key('nextTrainingCard')), findsOneWidget);
    expect(find.text('Επόμενη προπόνηση'), findsOneWidget);

    // RSVP updates the attendance counts.
    final before = _summaryText(tester);
    await tester.tap(find.byKey(const Key('rsvpYes')));
    await tester.pumpAndSettle();
    expect(_summaryText(tester), isNot(before));
  });

  testWidgets('an empty database shows friendly empty states', (tester) async {
    await _startApp(tester, empty: true);
    await tester.enterText(
      find.byKey(const Key('loginEmail')),
      'nikos@example.com',
    );
    await tester.enterText(find.byKey(const Key('loginPassword')), 'secret');
    await tester.tap(find.byKey(const Key('loginButton')));
    await tester.pumpAndSettle();

    // No rules published: no gate, straight to Home.
    expect(find.text('Δεν έχει προγραμματιστεί αγώνας'), findsOneWidget);
    expect(find.text('Δεν έχει προγραμματιστεί προπόνηση'), findsOneWidget);

    await _openTab(tester, 'Ομάδα');
    expect(find.text('Νίκος Κ.'), findsOneWidget);

    // A player (the captain here) starts on "Επόμενη".
    await _openTab(tester, 'Προπονήσεις');
    expect(find.text('Δεν υπάρχει επόμενη προπόνηση'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tabSchedule')));
    await tester.pumpAndSettle();
    expect(find.text('Καμία προπόνηση αυτή την εβδομάδα'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tabExercises')));
    await tester.pumpAndSettle();
    expect(find.text('Δεν υπάρχουν ασκήσεις ακόμα'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tabPlayers')));
    await tester.pumpAndSettle();
    expect(
      find.text('Δεν υπάρχουν ακόμα ολοκληρωμένες προπονήσεις αυτή τη σεζόν'),
      findsOneWidget,
    );

    await _openTab(tester, 'Αγώνες');
    expect(find.text('Δεν έχει προγραμματιστεί αγώνας'), findsOneWidget);
    expect(
      find.text('Η βαθμολογία δεν έχει καταχωριστεί ακόμα'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Δεν υπάρχουν κάρτες'),
      300,
      scrollable: _verticalList,
    );
    await tester.tap(find.text('Κύπελλο'));
    await tester.pumpAndSettle();
    expect(find.text('Δεν υπάρχουν αγώνες Κυπέλλου ακόμα'), findsOneWidget);

    await _openTab(tester, 'Προφίλ');
    expect(find.text('Δεν υπάρχουν ανακοινώσεις'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Αποσύνδεση'),
      300,
      scrollable: _verticalList,
    );
    await tester.tap(find.text('Κανονισμός ομάδας'));
    await tester.pumpAndSettle();
    expect(
      find.text('Ο κανονισμός δεν έχει δημοσιευτεί ακόμα'),
      findsOneWidget,
    );
    expect(find.text('Αποδοχή'), findsNothing);

    // No spinners left anywhere.
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('a member who already accepted the rules lands on Home', (
    tester,
  ) async {
    await _startApp(tester);
    await _logInAndAcceptRules(tester);

    // Log out…
    await ProviderScope.containerOf(
      tester.element(find.byType(ClubApp)),
    ).read(authControllerProvider.notifier).signOut();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('loginButton')), findsOneWidget);

    // …and back in: no rules gate this time (regression: it always showed).
    await tester.enterText(
      find.byKey(const Key('loginEmail')),
      'nikos@example.com',
    );
    await tester.enterText(find.byKey(const Key('loginPassword')), 'secret');
    await tester.tap(find.byKey(const Key('loginButton')));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      // Never on the rules page, not even for a frame.
      expect(find.text('Διάβασα και αποδέχομαι'), findsNothing);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nextTrainingCard')), findsOneWidget);
    expect(find.text('Διάβασα και αποδέχομαι'), findsNothing);
  });

  testWidgets('the login form only accepts an email', (tester) async {
    await _startApp(tester);
    await tester.enterText(find.byKey(const Key('loginEmail')), 'nikos');
    await tester.enterText(find.byKey(const Key('loginPassword')), 'secret');
    await tester.tap(find.byKey(const Key('loginButton')));
    await tester.pumpAndSettle();
    expect(find.text('Γράψε ένα έγκυρο email'), findsOneWidget);
    expect(find.byKey(const Key('nextMatchCard')), findsNothing);
  });

  testWidgets('every tab and the rules page render without errors', (
    tester,
  ) async {
    await _startApp(tester);
    await _logInAndAcceptRules(tester);

    // Specific positions, grouped by line.
    await _openTab(tester, 'Ομάδα');
    final teamList = find
        .descendant(
          of: find.byType(TeamScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Αμυντικοί'),
      300,
      scrollable: teamList,
    );
    expect(find.textContaining('Κεντρικός αμυντικός'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Εξτρέμ'),
      300,
      scrollable: teamList,
    );
    expect(find.text('Επιθετικοί'), findsOneWidget);
    expect(find.textContaining('Σέντερ φορ'), findsOneWidget);

    for (final tab in ['Ομάδα', 'Προπονήσεις', 'Αγώνες']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tab),
        ),
      );
      await tester.pumpAndSettle();
    }

    // Captain: no coach-only "Καταχώρηση" button on Matches.
    expect(find.text('Καταχώρηση'), findsNothing);

    await _openTab(tester, 'Προφίλ');

    // Scroll to the bottom so the settings list is fully on screen.
    await tester.scrollUntilVisible(
      find.text('Αποσύνδεση'),
      300,
      scrollable: _verticalList,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Κανονισμός ομάδας'));
    await tester.pumpAndSettle();
    // The acceptance note is below all the sections.
    await tester.scrollUntilVisible(
      find.textContaining('Αποδέχτηκες τον κανονισμό'),
      400,
      scrollable: _scrollableIn(RulesScreen),
    );
    expect(find.textContaining('Αποδέχτηκες τον κανονισμό'), findsOneWidget);
  });

  testWidgets('the team switches between list and card views', (tester) async {
    await _startApp(tester);
    await _logInAndAcceptRules(tester);
    await _openTab(tester, 'Ομάδα');

    // List first.
    await tester.scrollUntilVisible(
      find.byKey(const Key('playerTile-p9')),
      300,
      scrollable: _scrollableIn(TeamScreen),
    );
    expect(find.byType(SquadPlayerCard), findsNothing);

    await tester.tap(find.byKey(const Key('teamViewToggle')));
    await tester.pumpAndSettle();

    // Cards, still under the position headers.
    expect(find.byType(PlayerTile), findsNothing);
    expect(find.byType(SquadPlayerCard), findsWidgets);
    final card = find.byKey(const Key('playerCard-p9'));
    await tester.scrollUntilVisible(
      card,
      300,
      scrollable: _scrollableIn(TeamScreen),
    );
    await tester.drag(_scrollableIn(TeamScreen), const Offset(0, -200));
    await tester.pumpAndSettle();
    // Two cards per row on a phone.
    final cardSize = tester.getSize(card);
    expect(cardSize.width, lessThan(200));
    expect(cardSize.width, greaterThan(150));

    // Tapping a card opens the profile.
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.text('Προφίλ παίκτη'), findsOneWidget);

    // The choice is kept when coming back.
    Navigator.of(tester.element(find.text('Προφίλ παίκτη'))).pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('playerCard-p9')), findsOneWidget);
    await tester.tap(find.byKey(const Key('teamViewToggle')));
    await tester.pumpAndSettle();
    expect(find.byType(SquadPlayerCard), findsNothing);
    expect(find.byType(PlayerTile), findsWidgets);
  });

  testWidgets('a player card shows details, positions and stats', (
    tester,
  ) async {
    await _startApp(tester);
    await _logInAndAcceptRules(tester);
    await _openTab(tester, 'Ομάδα');

    final tile = find.byKey(const Key('playerTile-p9'));
    await tester.scrollUntilVisible(
      tile,
      300,
      scrollable: _scrollableIn(TeamScreen),
    );
    // Clear of the navigation bar.
    await tester.drag(_scrollableIn(TeamScreen), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();

    expect(find.text('Προφίλ παίκτη'), findsOneWidget);
    expect(find.text('Ύψος'), findsOneWidget);
    expect(find.text('Καλό πόδι'), findsOneWidget);
    expect(find.text('Στην ομάδα από'), findsOneWidget);
    expect(find.text('Αγαπημένες θέσεις'), findsOneWidget);
    // Striker is the favourite, winger the alternative.
    expect(find.text('Κεντρικός επιθετικός (Σέντερ φορ)'), findsWidgets);
    expect(find.text('Εξτρέμ'), findsOneWidget);
    // A captain can't edit someone else's card.
    expect(find.byKey(const Key('editPlayerProfile')), findsNothing);

    // This season: 5 goals. All time adds the earlier seasons.
    final perMatch = find.text('Γκολ ανά αγώνα');
    await _reveal(tester, perMatch);
    expect(find.text('5'), findsWidgets);
    expect(find.text('0,63'), findsOneWidget); // 5 goals in 8 matches
    await _reveal(tester, find.text('Σύνολο'));
    await tester.tap(find.text('Σύνολο'));
    await tester.pumpAndSettle();
    await _reveal(tester, perMatch);
    expect(find.text('0,63'), findsNothing);
  });

  testWidgets('a player edits their own card', (tester) async {
    await _startApp(tester);
    await _logInAndAcceptRules(tester);
    await _openTab(tester, 'Προφίλ');

    await tester.tap(find.byKey(const Key('myPlayerCard')));
    await tester.pumpAndSettle();
    expect(find.text('178 εκ.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('editPlayerProfile')));
    await tester.pumpAndSettle();
    // Positions and date joined are the coach's.
    expect(
      find.text(
        'Τις θέσεις και την ημερομηνία ένταξης τις ορίζει ο προπονητής.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('pickJoinDate')), findsNothing);

    await tester.enterText(find.byKey(const Key('playerHeight')), '300');
    final save = find.byKey(const Key('playerProfileSave'));
    await tester.scrollUntilVisible(
      save,
      300,
      scrollable: _scrollableIn(PlayerProfileEditScreen),
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Γράψε ύψος από 120 έως 230 εκ.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('playerHeight')), '181');
    await tester.scrollUntilVisible(
      save,
      300,
      scrollable: _scrollableIn(PlayerProfileEditScreen),
    );
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text('Προφίλ παίκτη'), findsOneWidget);
    expect(find.text('181 εκ.'), findsOneWidget);
  });

  testWidgets('the cup shows one table for phases A and B, then the Final 4', (
    tester,
  ) async {
    await _startApp(tester);
    await _logInAndAcceptRules(tester);
    await _openTab(tester, 'Αγώνες');
    await tester.tap(find.text('Κύπελλο'));
    await tester.pumpAndSettle();

    // Our next cup match is in phase B.
    await _reveal(tester, find.byKey(const Key('cupPhases')));
    expect(find.byKey(const Key('cupPhases')), findsOneWidget);
    expect(find.text('Βαθμολογία Κυπέλλου'), findsOneWidget);
    await _reveal(tester, find.text('Υπόλοιποι αγώνες'));
    // The other teams' results, each team with its crest.
    for (final team in ['[Ομάδα Ν]', '[Ομάδα Ο]']) {
      expect(
        find.descendant(
          of: find.byType(CupResultsList),
          matching: find.widgetWithText(TeamLabel, team),
        ),
        findsWidgets,
        reason: team,
      );
    }

    await _reveal(tester, find.byKey(const Key('cupPhases')));
    await tester.tap(find.text('Final 4'));
    await tester.pumpAndSettle();
    expect(find.text('[Ομάδα Ρ]'), findsOneWidget);
    expect(find.text('Ήδη στο Final 4'), findsOneWidget);
    expect(find.text('1ος βαθμολογίας'), findsOneWidget);
    expect(find.text('3ος βαθμολογίας'), findsOneWidget);
  });
}

Future<void> _startApp(WidgetTester tester, {bool empty = false}) async {
  // Phone-sized screen.
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (empty)
          backendProvider.overrideWithValue(
            MockRepository.empty(DateTime.now()),
          ),
      ],
      child: const ClubApp(useGoogleFonts: false),
    ),
  );
  await tester.pumpAndSettle();
}

/// Scrolls [finder] fully into view.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

/// The main scrolling list of a screen.
Finder _scrollableIn(Type screen) => find
    .descendant(of: find.byType(screen), matching: find.byType(Scrollable))
    .first;

Future<void> _openTab(WidgetTester tester, String label) async {
  final tab = find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );
  // On a phone the menu slides: bring the tab into view first.
  await tester.ensureVisible(tab);
  await tester.pumpAndSettle();
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

/// Logs in; the rules gate must appear first, then Home after accepting.
Future<void> _logInAndAcceptRules(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('loginEmail')),
    'nikos@example.com',
  );
  await tester.enterText(find.byKey(const Key('loginPassword')), 'secret');
  await tester.tap(find.byKey(const Key('loginButton')));
  await tester.pumpAndSettle();

  expect(
    find.text(
      'Για να συνεχίσεις, διάβασε και αποδέξου τον κανονισμό της ομάδας.',
    ),
    findsOneWidget,
  );
  await tester.scrollUntilVisible(find.text('Αποδοχή'), 300);
  await tester.tap(find.text('Διάβασα και αποδέχομαι'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Αποδοχή'));
  await tester.pumpAndSettle();
}

String _summaryText(WidgetTester tester) =>
    tester.widget<Text>(find.textContaining('έρχονται')).data!;

/// The page's vertical list (the bottom menu scrolls sideways too).
final _verticalList = find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;
