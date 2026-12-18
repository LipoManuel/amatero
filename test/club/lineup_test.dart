import 'package:amatero/club/app.dart';
import 'package:amatero/club/core/router/app_router.dart';
import 'package:amatero/club/data/models/models.dart';
import 'package:amatero/club/data/repositories/mock_repository.dart';
import 'package:amatero/club/data/repositories/repository_providers.dart';
import 'package:amatero/club/features/auth/auth_controller.dart';
import 'package:amatero/club/features/lineup/lineup_editor_screen.dart';
import 'package:amatero/club/features/lineup/lineup_pitch.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Starting eleven: the pure helpers, the mock backend and both screens.

Member _player(String id, Position fav, {List<Position> alt = const []}) =>
    Member(
      id: id,
      fullName: 'Παίκτης $id',
      title: '',
      permissionLevel: PermissionLevel.player,
      shirtNumber: int.parse(id.substring(1)),
      favouritePositions: [fav],
      alternativePositions: alt,
    );

void main() {
  _dragTests();

  group('helpers', () {
    test('autoLineup fills every spot by position, goalkeeper first', () {
      final squad = [
        _player('p1', Position.goalkeeper),
        _player('p2', Position.fullBack),
        _player('p3', Position.fullBack),
        _player('p4', Position.centreBack),
        _player('p5', Position.centreBack),
        _player('p6', Position.defensiveMidfielder),
        _player('p7', Position.centralMidfielder),
        _player('p8', Position.centralMidfielder),
        _player('p9', Position.striker),
        _player('p10', Position.attackingMidfielder),
        _player('p11', Position.striker),
        _player('p12', Position.goalkeeper),
        _player('p13', Position.winger, alt: [Position.striker]),
      ];
      final xi = autoLineup(Formation.f4312, squad);
      expect(xi.length, 11);
      expect(xi['p1']!.slot, Position.goalkeeper);
      expect(xi.containsKey('p12'), isFalse); // second goalkeeper on the bench
      expect(xi['p10']!.slot, Position.attackingMidfielder);
      expect(xi['p6']!.slot, Position.defensiveMidfielder);
      for (final e in xi.entries) {
        final m = squad.firstWhere((p) => p.id == e.key);
        expect(positionFit(m, e.value.slot), PositionFit.favourite);
      }
    });

    test('a goalkeeper never fills an outfield gap', () {
      final xi = autoLineup(Formation.f442, [
        _player('p1', Position.goalkeeper),
        _player('p12', Position.goalkeeper),
        _player('p9', Position.striker),
      ]);
      expect(xi.keys, containsAll(['p1', 'p9']));
      expect(xi.containsKey('p12'), isFalse);
    });

    test('changing formation keeps the players, back to front', () {
      final xi = autoLineup(Formation.f442, [
        for (var i = 1; i <= 11; i++)
          _player('p$i', i == 1 ? Position.goalkeeper : Position.striker),
      ]);
      final moved = applyFormation(xi, Formation.f352);
      expect(moved.keys.toSet(), xi.keys.toSet());
      expect(moved['p1']!.slot, Position.goalkeeper);
      expect(
        moved.values.where((s) => s.slot == Position.centreBack).length,
        3,
      );
    });

    test('empty spots are the formation places nobody stands near', () {
      final spots = Formation.f433.spots;
      final starters = {for (var i = 0; i < 9; i++) 'p$i': spots[i]};
      final free = emptySpots(starters, Formation.f433);
      expect(free, [spots[9], spots[10]]);
    });

    test('slotAt names the zone of the pitch', () {
      expect(slotAt(.5, .9), Position.goalkeeper);
      expect(slotAt(.5, .72), Position.centreBack);
      expect(slotAt(.1, .72), Position.fullBack);
      expect(slotAt(.5, .45), Position.centralMidfielder);
      expect(slotAt(.9, .2), Position.winger);
      expect(slotAt(.5, .1), Position.striker);
    });
  });

  test('saveLineup replaces the squad and keeps who played', () async {
    final repo = MockRepository(DateTime.now());
    await repo.setPlayed('l-next', 'p1', played: true);
    await repo.saveLineup(
      'l-next',
      const LineupInput(
        formation: '4-4-2',
        starters: {
          'p1': LineupSpot(slot: Position.goalkeeper, x: .5, y: .9),
          'p9': LineupSpot(slot: Position.striker, x: .4, y: .2),
        },
        substitutes: ['p12'],
      ),
    );
    final call = (await repo.fetchSquadCalls()).firstWhere(
      (c) => c.matchId == 'l-next',
    );
    expect(call.memberIds, {'p1', 'p9', 'p12'});
    expect(call.formation, '4-4-2');
    expect(call.substituteIds.toList(), ['p12']);
    expect(call.playedIds, {'p1'});
    expect(call.published, isTrue);
  });

  testWidgets('a player sees the published lineup of the next match', (
    tester,
  ) async {
    await _startAndLogIn(tester);
    final matchesTab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Αγώνες'),
    );
    // On a phone the menu slides: bring the tab into view first.
    await tester.ensureVisible(matchesTab);
    await tester.pumpAndSettle();
    await tester.tap(matchesTab);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_right_rounded).first);
    await tester.pumpAndSettle();

    expect(find.text('Αποστολή αγώνα'), findsOneWidget);
    expect(find.text('ΑΡΧΙΚΗ ΕΝΔΕΚΑΔΑ'), findsOneWidget);
    expect(find.text('11/11  ·  4-3-1-2'), findsOneWidget);
    expect(find.textContaining('Είσαι'), findsOneWidget);
    // Players can't edit it.
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
  });

  testWidgets('the coach swaps players, changes formation and publishes', (
    tester,
  ) async {
    final container = await _startAndLogIn(tester);
    container
        .read(authControllerProvider.notifier)
        .debugSetLevel(PermissionLevel.coach);
    await tester.pumpAndSettle();
    container.read(routerProvider).push(AppRoutes.lineup('l-next'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(LineupEditorScreen), findsOneWidget);
    expect(find.text('Δημοσιευμένη · τη βλέπουν οι παίκτες'), findsOneWidget);

    final repo = container.read(backendProvider) as MockRepository;
    final before = (await repo.fetchSquadCalls()).firstWhere(
      (c) => c.matchId == 'l-next',
    );
    final starter = before.lineup.keys.firstWhere(
      (id) => before.lineup[id]!.slot != Position.goalkeeper,
    );
    final sub = before.substituteIds.first;

    // Tap a starter, then a substitute: they swap.
    await _centre(tester, find.byKey(Key('lineupCard-$starter')));
    await tester.tap(find.byKey(Key('lineupCard-$starter')));
    await tester.pump();
    await _centre(tester, find.byKey(Key('lineupCard-$sub')));
    await tester.tap(find.byKey(Key('lineupCard-$sub')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<LineupCard>(find.byKey(Key('lineupCard-$sub'))).slot,
      isNotNull, // now on the pitch
    );

    // Back to the top, where the formations are.
    await tester.drag(
      find
          .descendant(
            of: find.byType(LineupEditorScreen),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, 3000),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('4-4-2'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('lineupPublish')));
    await tester.pumpAndSettle();
    expect(find.text('Η ενδεκάδα δημοσιεύτηκε'), findsOneWidget);

    final after = (await repo.fetchSquadCalls()).firstWhere(
      (c) => c.matchId == 'l-next',
    );
    expect(after.formation, '4-4-2');
    expect(after.lineup.containsKey(sub), isTrue);
    expect(after.lineup.containsKey(starter), isFalse);
    expect(after.memberIds, before.memberIds);
    expect(after.lineup.length, 11);
  });
}

void _dragTests() {
  testWidgets('dragging moves a card freely and swaps with a substitute', (
    tester,
  ) async {
    final container = await _startAndLogIn(tester);
    container
        .read(authControllerProvider.notifier)
        .debugSetLevel(PermissionLevel.coach);
    await tester.pumpAndSettle();
    container.read(routerProvider).push(AppRoutes.lineup('l-next'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    final repo = container.read(backendProvider) as MockRepository;
    final before = (await repo.fetchSquadCalls()).firstWhere(
      (c) => c.matchId == 'l-next',
    );
    final striker = before.lineup.keys.firstWhere(
      (id) => before.lineup[id]!.slot == Position.striker,
    );
    final sub = before.substituteIds.first;

    Future<void> drag(Finder from, Offset to) async {
      final gesture = await tester.startGesture(tester.getCenter(from));
      await gesture.moveBy(const Offset(0, 20));
      await tester.pump();
      await gesture.moveTo(to);
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
    }

    // Free move: a bit to the right on the grass.
    final card = find.byKey(Key('lineupCard-$striker'));
    await _centre(tester, card);
    await drag(card, tester.getCenter(card) + const Offset(30, 10));

    // Onto a substitute: they swap.
    final defender = before.lineup.keys.firstWhere(
      (id) => before.lineup[id]!.slot == Position.centreBack,
    );
    final subCard = find.byKey(Key('lineupCard-$sub'));
    final defCard = find.byKey(Key('lineupCard-$defender'));
    // Scroll down to the bench (a drag here would grab a card).
    final list = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(LineupEditorScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    list.position.jumpTo(list.position.pixels + 400);
    await tester.pumpAndSettle();
    await _centre(tester, subCard, alignment: .8);
    await drag(defCard, tester.getCenter(subCard));

    await tester.tap(find.byKey(const Key('lineupPublish')));
    await tester.pumpAndSettle();

    final after = (await repo.fetchSquadCalls()).firstWhere(
      (c) => c.matchId == 'l-next',
    );
    expect(after.lineup[striker]!.x, greaterThan(before.lineup[striker]!.x));
    expect(after.lineup[striker]!.slot, Position.striker);
    expect(after.lineup[sub], before.lineup[defender]);
    expect(after.lineup.containsKey(defender), isFalse);
    expect(after.memberIds, before.memberIds);
  });
}

Future<ProviderContainer> _startAndLogIn(WidgetTester tester) async {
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

  return ProviderScope.containerOf(tester.element(find.byType(ClubApp)));
}

/// Scrolls [finder] to the middle of the screen, clear of the bottom bar.
Future<void> _centre(
  WidgetTester tester,
  Finder finder, {
  double alignment = .5,
}) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: alignment);
  await tester.pumpAndSettle();
}
