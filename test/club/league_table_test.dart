import 'package:amatero/club/app.dart';
import 'package:amatero/club/data/data_providers.dart';
import 'package:amatero/club/data/models/models.dart';
import 'package:amatero/club/data/repositories/repository_providers.dart';
import 'package:amatero/club/features/auth/auth_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// League table that starts from typed-in numbers (migration 0014) and keeps
// counting from the matches after the baseline day.

void main() {
  group('computeLeagueTable', () {
    const us = Team(id: 'us', name: 'Αστέρας Ιτέας', isUs: true);

    // Α' ΕΠΣ Φωκίδας after the first round: only played + points known.
    StandingRow start(String id, String name, int points, int pos) =>
        StandingRow(
          id: 'st_$id',
          teamId: id,
          position: pos,
          team: name,
          played: 7,
          won: 0,
          drawn: 0,
          lost: 0,
          goalsFor: 0,
          goalsAgainst: 0,
          points: points,
          isUs: id == 'us',
        );
    final stored = [
      start('des', 'Ησαΐας Δεσφίνας', 17, 1),
      start('eup', 'Απόλλων Ευπαλίου', 16, 2),
      start('gra', 'Ανδρούτσος Γραβιάς', 16, 3),
      start('us', 'Αστέρας Ιτέας', 10, 4),
      start('gal', 'ΠΑΣ Οιάνθη Γαλαξιδίου', 9, 5),
      start('gly', 'Γλυφάδα', 4, 6),
      start('aka', 'Ακαδημία Ποδοσφαίρου Ιτέας', 3, 7),
      start('a94', 'Ακαδημία 9 4', 0, 8),
    ];
    final baseline = LeagueBaseline(
      season: '2026-27',
      countedUntil: DateTime(2026, 12, 10),
    );

    FootballMatch ours(
      String id,
      String opponentId,
      DateTime kickoff, {
      Competition competition = Competition.league,
      int? our,
      int? their,
    }) => FootballMatch(
      id: id,
      competition: competition,
      cupPhase: competition == Competition.cup ? CupPhase.phaseA : null,
      roundLabel: 'x',
      isHome: true,
      opponent: opponentId,
      opponentId: opponentId,
      kickoff: kickoff,
      venue: '',
      ourScore: our,
      theirScore: their,
      season: '2026-27',
    );

    LeagueResult other(
      String home,
      String away,
      DateTime? kickoff, [
      int? hs,
      int? as,
    ]) => LeagueResult(
      id: '$home-$away',
      season: '2026-27',
      roundLabel: '8η αγωνιστική',
      homeTeamId: home,
      homeTeam: home,
      awayTeamId: away,
      awayTeam: away,
      kickoff: kickoff,
      homeScore: hs,
      awayScore: as,
    );

    test('without a baseline the typed-in table is shown as it is', () {
      final table = computeLeagueTable(
        stored: stored,
        baseline: null,
        us: us,
        ourMatches: [
          ours('m', 'gly', DateTime(2026, 12, 13), our: 5, their: 0),
        ],
        others: const [],
      );
      expect(identical(table, stored), isTrue);
    });

    test('adds only the league matches after the baseline day', () {
      final table = computeLeagueTable(
        stored: stored,
        baseline: baseline,
        us: us,
        ourMatches: [
          // 8th matchday: counts.
          ours('m8', 'gly', DateTime(2026, 12, 13, 15), our: 2, their: 1),
          // In the first round, already inside the typed-in 10 points.
          ours('m1', 'aka', DateTime(2026, 10, 4), our: 3, their: 0),
          // On the baseline day itself: already counted too.
          ours('m7', 'a94', DateTime(2026, 12, 10, 18), our: 1, their: 0),
          // Not played yet, and a cup match: never count.
          ours('m9', 'des', DateTime(2026, 12, 20)),
          ours(
            'c1',
            'gal',
            DateTime(2026, 12, 14),
            competition: Competition.cup,
            our: 4,
            their: 0,
          ),
        ],
        others: [
          other('des', 'eup', DateTime(2026, 12, 13), 0, 1),
          other('gra', 'gal', null, 1, 1), // no date: counts
          other('aka', 'a94', DateTime(2026, 12, 9), 5, 0), // too early
          other('aka', 'gly', DateTime(2026, 12, 20)), // not played
        ],
      );

      expect(table.map((r) => r.teamId), [
        'eup', // 16 + 3
        'gra', // 16 + 1, goal difference 0
        'des', // 17, goal difference -1
        'us', // 10 + 3
        'gal', // 9 + 1
        'gly', // 4
        'aka', // 3
        'a94', // 0
      ]);
      expect(table.map((r) => r.points), [19, 17, 17, 13, 10, 4, 3, 0]);
      expect(table.map((r) => r.position), [1, 2, 3, 4, 5, 6, 7, 8]);

      final ourRow = table.firstWhere((r) => r.isUs);
      expect(ourRow.played, 8);
      expect(ourRow.won, 1);
      expect(ourRow.goalsFor, 2);
      expect(ourRow.goalsAgainst, 1);
      // Wins/draws/losses of the first round are unknown.
      expect(ourRow.hasBreakdown, isFalse);
      // The stored row keeps its id, so the editor can still open it.
      expect(ourRow.id, 'st_us');
    });

    test('ties: goal difference, then the typed-in position', () {
      final table = computeLeagueTable(
        stored: stored,
        baseline: baseline,
        us: us,
        ourMatches: const [],
        others: [other('gra', 'a94', DateTime(2026, 12, 13), 2, 0)],
      );
      // Ανδρούτσος (19, +2) passes Ησαΐας (17); Απόλλων stays 3rd on 16.
      expect(table.take(3).map((r) => r.teamId), ['gra', 'des', 'eup']);

      final level = computeLeagueTable(
        stored: stored,
        baseline: baseline,
        us: us,
        ourMatches: const [],
        others: const [],
      );
      // Απόλλων and Ανδρούτσος, both 16: the typed-in order stays.
      expect(level.map((r) => r.teamId).take(3), ['des', 'eup', 'gra']);
    });

    test('a round shows the other teams and our match of that round', () {
      final rounds = leagueRoundsOf(
        season: '2026-27',
        baseline: baseline,
        teams: const [us],
        matches: [
          // 7th matchday, inside the typed-in table: shown, same label.
          FootballMatch(
            id: 'm7',
            competition: Competition.league,
            roundLabel: '7η αγωνιστική',
            isHome: true,
            opponent: 'Ακαδημία 9 4',
            opponentId: 'a94',
            kickoff: DateTime(2026, 12, 6),
            venue: '',
            ourScore: 4,
            theirScore: 0,
            season: '2026-27',
          ),
          // An older round nobody created: not shown.
          ours('m1', 'aka', DateTime(2026, 10, 4), our: 3, their: 0),
        ],
        results: [
          LeagueResult(
            id: 'r1',
            season: '2026-27',
            roundLabel: '7η αγωνιστική',
            homeTeamId: 'eup',
            homeTeam: 'Απόλλων Ευπαλίου',
            awayTeamId: 'gra',
            awayTeam: 'Ανδρούτσος Γραβιάς',
            kickoff: DateTime(2026, 12, 6),
            homeScore: 3,
            awayScore: 1,
          ),
          other('des', 'gly', DateTime(2026, 12, 20)), // 8η, fixture only
        ],
      );
      expect(rounds.map((r) => r.label), ['8η αγωνιστική', '7η αγωνιστική']);
      expect(rounds.first.matches.single.scoreLabel, isNull);
      final seventh = rounds.last.matches;
      expect(seventh.map((m) => '${m.homeTeam} – ${m.awayTeam}'), [
        'Απόλλων Ευπαλίου – Ανδρούτσος Γραβιάς',
        'Αστέρας Ιτέας – Ακαδημία 9 4',
      ]);
      expect(seventh.map((m) => m.scoreLabel), ['3 – 1', '4 – 0']);
    });

    test('a team that is not in the typed-in table starts from zero', () {
      final table = computeLeagueTable(
        stored: const [],
        baseline: baseline,
        us: us,
        ourMatches: [
          ours('m', 'new', DateTime(2026, 12, 13), our: 0, their: 2),
        ],
        others: const [],
      );
      expect(table.map((r) => r.teamId), ['new', 'us']);
      expect(table.first.points, 3);
      expect(table.first.hasBreakdown, isTrue);
      expect(table.last.lost, 1);
    });
  });

  testWidgets('admin types in points only and turns on counting', (
    tester,
  ) async {
    final container = await _startAndLogIn(tester);
    container
        .read(authControllerProvider.notifier)
        .debugSetLevel(PermissionLevel.admin);
    await _openStandingsEditor(tester);

    // Off by default: the table is typed in by hand, as before.
    expect(await container.read(leagueBaselineProvider.future), isNull);
    expect(find.text('Αρχική βαθμολογία'), findsNothing);
    await tester.tap(find.byKey(const Key('leagueCountSwitch')));
    await tester.pumpAndSettle();
    expect(find.text('Αρχική βαθμολογία'), findsOneWidget);
    expect(find.byKey(const Key('leagueCountedUntil')), findsOneWidget);
    expect(await container.read(leagueBaselineProvider.future), isNotNull);

    // Only played + points for the first team.
    final first = (await container.read(standingsProvider.future)).first;
    await tester.tap(find.byKey(ValueKey('baseline_${first.teamId}')));
    await tester.pumpAndSettle();
    for (final key in ['won', 'drawn', 'lost', 'gf', 'ga']) {
      await tester.enterText(find.byKey(Key('standing_$key')), '0');
    }
    await tester.enterText(find.byKey(const Key('standing_played')), '7');
    await tester.enterText(find.byKey(const Key('standing_points')), '17');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('standing_save')));
    await tester.pumpAndSettle();

    final saved = (await container.read(
      standingsProvider.future,
    )).firstWhere((r) => r.teamId == first.teamId);
    expect(saved.played, 7);
    expect(saved.points, 17);
    expect(saved.hasBreakdown, isFalse);
    expect(
      find.descendant(
        of: find.byKey(ValueKey('baseline_${first.teamId}')),
        matching: find.text('Α 7'),
      ),
      findsOneWidget,
    );

    // Played can't be fewer than the wins + draws + losses.
    await tester.tap(find.byKey(ValueKey('baseline_${first.teamId}')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('standing_won')), '8');
    await tester.tap(find.byKey(const Key('standing_save')));
    await tester.pumpAndSettle();
    expect(find.text('Λιγότεροι από Ν + Ι + Η'), findsOneWidget);
    Navigator.of(tester.element(find.byKey(const Key('standing_save')))).pop();
    await tester.pumpAndSettle();

    // Further down: the rounds and the live table.
    await tester.scrollUntilVisible(
      find.byKey(const Key('addLeagueRound')),
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(find.text('Αγωνιστικές'), findsOneWidget);
  });

  testWidgets('admin creates a round as fixtures, then saves the scores', (
    tester,
  ) async {
    final container = await _startAndLogIn(tester);
    container
        .read(authControllerProvider.notifier)
        .debugSetLevel(PermissionLevel.admin);
    final repo = container.read(matchRepositoryProvider);
    final season = seasonOf(DateTime.now());
    await repo.setLeagueBaseline(
      DateTime.now().subtract(const Duration(days: 1)),
      season: season,
    );
    final stored = await repo.fetchStandings();
    final teams = await repo.fetchTeams();
    final us = teams.firstWhere((t) => t.isUs);
    final others = stored.where((r) => !r.isUs).toList();
    final matchesBefore = (await repo.fetchMatches()).length;
    Team teamOf(StandingRow r) => teams.firstWhere((t) => t.id == r.teamId);

    await _openStandingsEditor(tester);
    final list = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;
    Finder formList() => find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .last;

    Future<void> pick(String key, Team team) async {
      await tester.scrollUntilVisible(
        find.byKey(Key(key)),
        200,
        scrollable: formList(),
      );
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(team.name).last);
      await tester.pumpAndSettle();
    }

    Future<void> save() async {
      await tester.scrollUntilVisible(
        find.byKey(const Key('round_save')),
        200,
        scrollable: formList(),
      );
      await tester.tap(find.byKey(const Key('round_save')));
      await tester.pumpAndSettle();
    }

    await tester.scrollUntilVisible(
      find.byKey(const Key('addLeagueRound')),
      300,
      scrollable: list,
    );
    // The floating "add team" button may cover it: press it directly.
    tester
        .widget<ButtonStyleButton>(find.byKey(const Key('addLeagueRound')))
        .onPressed!();
    await tester.pumpAndSettle();

    // Our team can't be picked: our match comes from Matches.
    await tester.tap(find.byKey(const Key('round_0_home')));
    await tester.pumpAndSettle();
    expect(find.text(us.name), findsNothing);
    await tester.tap(find.text(teamOf(others[0]).name).last);
    await tester.pumpAndSettle();

    // Match 1 not played yet; match 2 already 0-0.
    await pick('round_0_away', teamOf(others[1]));
    await pick('round_1_home', teamOf(others[2]));
    await pick('round_1_away', teamOf(others[3]));
    await tester.enterText(find.byKey(const Key('round_1_homeScore')), '0');
    await tester.enterText(find.byKey(const Key('round_1_awayScore')), '0');
    await save();

    var results = await repo.fetchLeagueResults();
    expect(results, hasLength(2));
    expect(results.where((r) => r.isPlayed), hasLength(1));
    expect((await repo.fetchMatches()).length, matchesBefore);

    Future<int> points(String teamId) async => computeLeagueTable(
      stored: stored,
      baseline: await repo.fetchLeagueBaseline(season: season),
      us: us,
      ourMatches: await repo.fetchMatches(),
      others: await repo.fetchLeagueResults(),
    ).firstWhere((r) => r.teamId == teamId).points;

    expect(await points(others[0].teamId), others[0].points);
    expect(await points(others[2].teamId), others[2].points + 1);
    expect(await points(others[3].teamId), others[3].points + 1);

    // After the games: open the round and save the missing score.
    final label = results.first.roundLabel;
    await tester.scrollUntilVisible(
      find.byKey(ValueKey('round_$label')),
      200,
      scrollable: list,
    );
    await tester.tap(find.byKey(ValueKey('editRound_$label')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('round_2_home')), findsNothing);
    await tester.enterText(find.byKey(const Key('round_0_homeScore')), '3');
    await tester.enterText(find.byKey(const Key('round_0_awayScore')), '1');
    await save();

    results = await repo.fetchLeagueResults();
    expect(results, hasLength(2));
    expect(results.every((r) => r.isPlayed), isTrue);
    expect(await points(others[0].teamId), others[0].points + 3);
    expect(await points(others[1].teamId), others[1].points);
  });

  testWidgets('everyone sees the round results as a match / score table', (
    tester,
  ) async {
    final container = await _startAndLogIn(tester);
    final repo = container.read(matchRepositoryProvider);
    final others = (await repo.fetchStandings()).where((r) => !r.isUs).toList();
    await repo.saveLeagueResult(
      LeagueResultInput(
        season: seasonOf(DateTime.now()),
        roundLabel: '7η αγωνιστική',
        homeTeamId: others[0].teamId,
        awayTeamId: others[1].teamId,
        kickoff: DateTime.now(),
        homeScore: 3,
        awayScore: 1,
      ),
    );
    container.invalidate(leagueResultsProvider);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Αγώνες'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('roundResultsPicker')),
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Αποτελέσματα αγωνιστικής'), findsOneWidget);
    expect(find.text('ΑΓΩΝΑΣ'), findsOneWidget);
    expect(find.text('${others[0].team} – ${others[1].team}'), findsOneWidget);
    expect(find.text('3-1'), findsOneWidget);
  });

  testWidgets('admin taps one match, types the score and saves', (
    tester,
  ) async {
    final container = await _startAndLogIn(tester);
    container
        .read(authControllerProvider.notifier)
        .debugSetLevel(PermissionLevel.admin);
    final repo = container.read(matchRepositoryProvider);
    final season = seasonOf(DateTime.now());
    await repo.setLeagueBaseline(
      DateTime.now().subtract(const Duration(days: 1)),
      season: season,
    );
    final stored = await repo.fetchStandings();
    final others = stored.where((r) => !r.isUs).toList();
    await repo.saveLeagueResult(
      LeagueResultInput(
        season: season,
        roundLabel: '8η αγωνιστική',
        homeTeamId: others[0].teamId,
        awayTeamId: others[1].teamId,
        kickoff: DateTime.now(),
      ),
    );
    container
      ..invalidate(leagueResultsProvider)
      ..invalidate(leagueBaselineProvider);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Αγώνες'),
      ),
    );
    await tester.pumpAndSettle();
    final row = find.byKey(
      ValueKey('roundRow_${others[0].teamId}_${others[1].teamId}'),
    );
    await tester.scrollUntilVisible(
      row,
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Σκορ αγώνα'), findsOneWidget);

    // Only one score: refused.
    await tester.enterText(find.byKey(const Key('score_home')), '2');
    await tester.tap(find.byKey(const Key('score_save')));
    await tester.pumpAndSettle();
    expect(find.text('Σκορ αγώνα'), findsOneWidget);
    expect((await repo.fetchLeagueResults()).single.isPlayed, isFalse);

    await tester.enterText(find.byKey(const Key('score_away')), '0');
    await tester.tap(find.byKey(const Key('score_save')));
    await tester.pumpAndSettle();
    expect(find.text('Σκορ αγώνα'), findsNothing);

    final saved = (await repo.fetchLeagueResults()).single;
    expect(saved.homeScore, 2);
    expect(saved.awayScore, 0);
    expect(find.text('2-0'), findsOneWidget);
    final table = computeLeagueTable(
      stored: stored,
      baseline: await repo.fetchLeagueBaseline(season: season),
      us: (await repo.fetchTeams()).firstWhere((t) => t.isUs),
      ourMatches: await repo.fetchMatches(),
      others: await repo.fetchLeagueResults(),
    );
    expect(
      table.firstWhere((r) => r.teamId == others[0].teamId).points,
      others[0].points + 3,
    );
  });

  testWidgets('a result after the baseline day moves the table', (
    tester,
  ) async {
    final container = await _startAndLogIn(tester);
    final repo = container.read(matchRepositoryProvider);
    final season = seasonOf(DateTime.now());
    final stored = await repo.fetchStandings();
    final last = stored.last;
    final other = stored.firstWhere((r) => !r.isUs && r.teamId != last.teamId);

    await repo.setLeagueBaseline(
      DateTime.now().subtract(const Duration(days: 1)),
      season: season,
    );
    // The last team wins by 9 and climbs.
    await repo.saveLeagueResult(
      LeagueResultInput(
        season: season,
        roundLabel: 'x',
        homeTeamId: last.teamId,
        awayTeamId: other.teamId,
        kickoff: DateTime.now(),
        homeScore: 9,
        awayScore: 0,
      ),
    );
    container
      ..invalidate(leagueBaselineProvider)
      ..invalidate(leagueResultsProvider);

    final table = computeLeagueTable(
      stored: await container.read(standingsProvider.future),
      baseline: await container.read(leagueBaselineProvider.future),
      us: (await container.read(
        teamsProvider.future,
      )).firstWhere((t) => t.isUs),
      ourMatches: await container.read(matchesProvider.future),
      others: await container.read(leagueResultsProvider.future),
    );
    final row = table.firstWhere((r) => r.teamId == last.teamId);
    expect(row.points, last.points + 3);
    expect(row.played, last.played + 1);
    expect(row.position, lessThan(last.position));
    final beaten = table.firstWhere((r) => r.teamId == other.teamId);
    expect(beaten.lost, other.lost + 1);
    // Our own (older) matches are already in the stored numbers.
    final ours = table.firstWhere((r) => r.isUs);
    final ourStart = stored.firstWhere((r) => r.isUs);
    expect(ours.played, ourStart.played);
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

  // Rules gate.
  await tester.scrollUntilVisible(find.text('Αποδοχή'), 300);
  await tester.tap(find.text('Διάβασα και αποδέχομαι'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Αποδοχή'));
  await tester.pumpAndSettle();

  return ProviderScope.containerOf(tester.element(find.byType(ClubApp)));
}

Future<void> _openStandingsEditor(WidgetTester tester) async {
  final profileTab = find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text('Προφίλ'),
  );
  await tester.ensureVisible(profileTab);
  await tester.pumpAndSettle();
  await tester.tap(profileTab);
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text('Αποσύνδεση'),
    300,
    scrollable: find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('manageEntry')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('tileStandings')));
  await tester.pumpAndSettle();
}
