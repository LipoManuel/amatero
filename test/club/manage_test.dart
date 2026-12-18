import 'package:amatero/club/app.dart';
import 'package:amatero/club/data/data_providers.dart';
import 'package:amatero/club/data/models/models.dart';
import 'package:amatero/club/data/repositories/mock_data.dart';
import 'package:amatero/club/data/repositories/repository_providers.dart';
import 'package:amatero/club/features/auth/auth_controller.dart';
import 'package:amatero/club/shared/widgets/crest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Management area, on the MockRepository (which mirrors the server rules).

void main() {
  testWidgets('captains have no management entry', (tester) async {
    await _startAndLogIn(tester);
    await _openProfileSettings(tester);
    expect(find.byKey(const Key('manageEntry')), findsNothing);
    // …but may post announcements to players.
    expect(find.byKey(const Key('newAnnouncement')), findsOneWidget);
  });

  testWidgets('admin sees every management tile', (tester) async {
    final container = await _startAndLogIn(tester);
    _setLevel(container, PermissionLevel.admin);
    await _openHub(tester);
    for (final key in [
      'tileMembers',
      'tileTrainings',
      'tileMatches',
      'tileOpponents',
      'tileStandings',
      'tileAnnouncements',
      'tileRules',
      'tileSettings',
      'tileEquipment',
    ]) {
      expect(find.byKey(Key(key)), findsOneWidget, reason: key);
    }
  });

  testWidgets('coach sees only players, trainings, matches, announcements', (
    tester,
  ) async {
    final container = await _startAndLogIn(tester);
    _setLevel(container, PermissionLevel.coach);
    await _openHub(tester);
    for (final key in [
      'tileMembers',
      'tileTrainings',
      'tileMatches',
      'tileAnnouncements',
    ]) {
      expect(find.byKey(Key(key)), findsOneWidget, reason: key);
    }
    for (final key in [
      'tileOpponents',
      'tileStandings',
      'tileRules',
      'tileSettings',
    ]) {
      expect(find.byKey(Key(key)), findsNothing, reason: key);
    }

    // The coach's member form: level fixed to player, no title field.
    await tester.tap(find.byKey(const Key('tileMembers')));
    await tester.pumpAndSettle();
    expect(find.text('Παίκτης'), findsWidgets);
    await tester.tap(find.text('Νέος παίκτης'));
    await tester.pumpAndSettle();
    expect(find.text('Τίτλος (π.χ. Πρόεδρος, Ποδοσφαιριστής)'), findsNothing);
    final level = tester.widget<DropdownButtonFormField<PermissionLevel>>(
      find.byKey(const Key('memberLevel')),
    );
    expect(level.onChanged, isNull);
  });

  testWidgets('admin creates a member and gets a one-time password', (
    tester,
  ) async {
    final container = await _startAndLogIn(tester);
    _setLevel(container, PermissionLevel.admin);
    await _openHub(tester);
    await tester.tap(find.byKey(const Key('tileMembers')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Νέο μέλος'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('memberEmail')),
      'new.player@example.com',
    );
    await tester.enterText(find.byKey(const Key('memberName')), 'Νέος Παίκτης');
    await tester.enterText(find.byKey(const Key('memberShirt')), '23');
    await tester.tap(find.byKey(const Key('memberSave')));
    await tester.pumpAndSettle();

    expect(find.text('Προσωρινός κωδικός'), findsOneWidget);
    expect(find.byKey(const Key('tempPassword')), findsOneWidget);
    await tester.tap(find.text('Έγινε'));
    await tester.pumpAndSettle();
    expect(find.text('Νέος Παίκτης'), findsOneWidget);

    // A duplicate shirt number is refused with a Greek message.
    await tester.tap(find.text('Νέο μέλος'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('memberEmail')),
      'other@example.com',
    );
    await tester.enterText(find.byKey(const Key('memberName')), 'Άλλος');
    await tester.enterText(find.byKey(const Key('memberShirt')), '23');
    await tester.tap(find.byKey(const Key('memberSave')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Το νούμερο 23 το φοράει ήδη'), findsOneWidget);
  });

  testWidgets('admin gives an opponent a crest and removes it', (tester) async {
    final container = await _startAndLogIn(tester);
    _setLevel(container, PermissionLevel.admin);
    final repo = container.read(matchRepositoryProvider);
    final team = (await repo.fetchTeams()).firstWhere((t) => !t.isUs);
    // The image picker can't run in a test: upload as the dialog would.
    final url = await repo.uploadTeamCrest([1, 2, 3], 'logo.png');
    await repo.saveTeam(Team(id: team.id, name: team.name, crestUrl: url));
    container.invalidate(teamsProvider);

    await _openHub(tester);
    await tester.tap(find.byKey(const Key('tileOpponents')));
    await tester.pumpAndSettle();
    final tile = find.widgetWithText(ListTile, team.name);
    expect(
      find.descendant(of: tile, matching: find.byType(TeamCrestImage)),
      findsOneWidget,
    );

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('Σήμα ομάδας'), findsOneWidget);
    expect(find.byKey(const Key('pickTeamCrest')), findsOneWidget);
    await tester.tap(find.byKey(const Key('removeTeamCrest')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('removeTeamCrest')), findsNothing);
    await tester.tap(find.text('Αποθήκευση'));
    await tester.pumpAndSettle();

    final saved = (await repo.fetchTeams()).firstWhere((t) => t.id == team.id);
    expect(saved.crestUrl, isNull);
    expect(
      find.descendant(of: tile, matching: find.byType(OpponentCrest)),
      findsOneWidget,
    );
  });

  testWidgets('a temporary password forces a new one at login', (tester) async {
    final container = await _startAndLogIn(tester);
    await container
        .read(memberRepositoryProvider)
        .resetMemberPassword(MockData.currentUserId);
    await container.read(authControllerProvider.notifier).refreshMember();
    await tester.pumpAndSettle();

    expect(find.text('Όρισε κωδικό'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'newpass123');
    await tester.enterText(fields.at(1), 'newpass123');
    await tester.tap(find.text('Αποθήκευση κωδικού'));
    await tester.pumpAndSettle();

    expect(find.text('Όρισε κωδικό'), findsNothing);
    expect(find.byKey(const Key('nextTrainingCard')), findsOneWidget);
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

void _setLevel(ProviderContainer container, PermissionLevel level) =>
    container.read(authControllerProvider.notifier).debugSetLevel(level);

Future<void> _openProfileSettings(WidgetTester tester) async {
  final profileTab = find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text('Προφίλ'),
  );
  // On a phone the menu slides: bring the last tab into view first.
  await tester.ensureVisible(profileTab);
  await tester.pumpAndSettle();
  await tester.tap(profileTab);
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text('Αποσύνδεση'),
    300,
    scrollable: _verticalList,
  );
  await tester.pumpAndSettle();
}

Future<void> _openHub(WidgetTester tester) async {
  await _openProfileSettings(tester);
  await tester.tap(find.byKey(const Key('manageEntry')));
  await tester.pumpAndSettle();
}

/// The page's vertical list (the bottom menu scrolls sideways too).
final _verticalList = find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;
