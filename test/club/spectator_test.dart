import 'package:amatero/club/app.dart';
import 'package:amatero/club/core/permissions/permissions.dart';
import 'package:amatero/club/data/data_providers.dart';
import 'package:amatero/club/data/models/models.dart';
import 'package:amatero/club/data/repositories/mock_repository.dart';
import 'package:amatero/club/data/repositories/read_only_backend.dart';
import 'package:amatero/club/data/repositories/repository_providers.dart';
import 'package:amatero/club/data/repositories/supabase_repository.dart';
import 'package:amatero/club/features/auth/auth_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Spectator (Θεατής): a read-only demo account. Sees what the admin sees,
// changes nothing. The database enforces the same (migration 0015).

Member _member(PermissionLevel level, {int? shirtNumber}) => Member(
  id: 'x',
  fullName: 'Demo Θεατής',
  title: '',
  permissionLevel: level,
  shirtNumber: shirtNumber,
);

void main() {
  group('permissions', () {
    test('a spectator sees every admin action and the management area', () {
      for (final action in AppAction.values) {
        expect(
          can(PermissionLevel.spectator, action),
          isTrue,
          reason: '$action',
        );
      }
      expect(canOpenManagement(PermissionLevel.spectator), isTrue);
      final spectator = _member(PermissionLevel.spectator);
      expect(spectator.isSpectator, isTrue);
      expect(spectator.seesAsAdmin, isTrue);
      expect(_member(PermissionLevel.coach).seesAsAdmin, isFalse);
    });

    test('a spectator never counts in attendance', () {
      expect(
        countsInAttendance(_member(PermissionLevel.spectator, shirtNumber: 5)),
        isFalse,
      );
    });
  });

  group('ReadOnlyBackend', () {
    test('reads pass through, writes are refused and change nothing', () async {
      final inner = MockRepository(DateTime.now());
      final backend = ReadOnlyBackend(inner);

      expect(
        (await backend.fetchMembers()).length,
        (await inner.fetchMembers()).length,
      );
      final before = await backend.fetchSettings();

      await expectLater(
        backend.saveSettings(
          ClubSettings(
            yellowsPerSuspension: before.yellowsPerSuspension + 1,
            rsvpLockHours: before.rsvpLockHours,
          ),
        ),
        throwsA(isA<ReadOnlyFailure>()),
      );
      await expectLater(
        backend.deleteSession((await backend.fetchSessions()).first.id),
        throwsA(isA<ReadOnlyFailure>()),
      );
      await expectLater(
        backend.createAnnouncement(
          title: 't',
          body: 'b',
          audience: Audience.all,
        ),
        throwsA(isA<ReadOnlyFailure>()),
      );

      expect(
        (await inner.fetchSettings()).yellowsPerSuspension,
        before.yellowsPerSuspension,
      );
    });

    test('the database refusal becomes the same read-only failure', () {
      final f = postgrestFailure(
        '42501',
        'Λειτουργία θεατή: δεν επιτρέπονται αλλαγές.',
        null,
      );
      expect(f, isA<ReadOnlyFailure>());
      expect(f.code, ReadOnlyFailure.readOnlyCode);
    });
  });

  testWidgets('a spectator gets the read-only backend and a banner', (
    tester,
  ) async {
    final container = await _startAsAdmin(tester);
    expect(container.read(dataBackendProvider), isNot(isA<ReadOnlyBackend>()));
    expect(find.byKey(const Key('spectatorBanner')), findsNothing);

    _setLevel(container, PermissionLevel.spectator);
    await tester.pumpAndSettle();
    expect(container.read(dataBackendProvider), isA<ReadOnlyBackend>());
    expect(container.read(memberRepositoryProvider), isA<ReadOnlyBackend>());
    expect(find.byKey(const Key('spectatorBanner')), findsOneWidget);
  });

  testWidgets('a spectator opens every admin tile but cannot save', (
    tester,
  ) async {
    final container = await _startAsAdmin(tester);
    _setLevel(container, PermissionLevel.spectator);
    await tester.pumpAndSettle();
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

    await tester.tap(find.byKey(const Key('tileSettings')));
    await tester.pumpAndSettle();
    final yellows = tester.widget<Text>(find.byKey(const Key('yellowsValue')));
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Λειτουργία θεατή: μπορείς να δεις τα πάντα, αλλά δεν αποθηκεύεται '
        'καμία αλλαγή.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('yellowsValue'))).data,
      yellows.data,
    );
  });

  testWidgets('the admin can assign the spectator role', (tester) async {
    await _startAsAdmin(tester);
    await _openMemberForm(tester, 'Νέο μέλος');
    await tester.tap(find.byKey(const Key('memberLevel')));
    await tester.pumpAndSettle();
    expect(find.text('Θεατής'), findsWidgets);
  });

  testWidgets('a coach never sees the spectator role', (tester) async {
    final container = await _startAsAdmin(tester);
    _setLevel(container, PermissionLevel.coach);
    await tester.pumpAndSettle();
    await _openMemberForm(tester, 'Νέος παίκτης');
    await tester.tap(find.byKey(const Key('memberLevel')));
    await tester.pumpAndSettle();
    expect(find.text('Θεατής'), findsNothing);
  });

  testWidgets('spectator accounts are left out of the team', (tester) async {
    final container = await _startAsAdmin(tester);
    final all = await container.read(memberRepositoryProvider).fetchMembers();
    final created = await container
        .read(memberRepositoryProvider)
        .createMember(
          const MemberInput(
            fullName: 'Demo Πελάτης',
            email: 'demo@example.com',
            level: PermissionLevel.spectator,
          ),
          caller: PermissionLevel.admin,
        );
    container.invalidate(membersProvider);
    final team = await container.read(membersProvider.future);
    expect(team.any((m) => m.id == created.memberId), isFalse);
    expect(team.length, all.length);
  });
}

Future<ProviderContainer> _startAsAdmin(WidgetTester tester) async {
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

  final container = ProviderScope.containerOf(
    tester.element(find.byType(ClubApp)),
  );
  _setLevel(container, PermissionLevel.admin);
  await tester.pumpAndSettle();
  return container;
}

Future<void> _openMemberForm(WidgetTester tester, String newLabel) async {
  await _openHub(tester);
  await tester.tap(find.byKey(const Key('tileMembers')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(newLabel));
  await tester.pumpAndSettle();
}

void _setLevel(ProviderContainer container, PermissionLevel level) =>
    container.read(authControllerProvider.notifier).debugSetLevel(level);

Future<void> _openHub(WidgetTester tester) async {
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
}
