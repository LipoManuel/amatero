import 'package:amatero/club/app.dart';
import 'package:amatero/club/data/models/member.dart';
import 'package:amatero/club/features/auth/auth_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// "Εξοπλισμός" and the sliding bottom menu, on the MockRepository.

void main() {
  testWidgets('a narrow phone slides the menu to reach every tab', (
    tester,
  ) async {
    await _startAndLogIn(tester, width: 360);

    // Six tabs don't fit 360 px: the menu scrolls sideways.
    final scroll = find.byKey(const Key('navScroll'));
    expect(scroll, findsOneWidget);
    final profile = _navLabel('Προφίλ');
    expect(tester.getCenter(profile).dx, greaterThan(360));

    await tester.drag(scroll, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(tester.getCenter(profile).dx, lessThan(360));
    await tester.tap(profile);
    await tester.pumpAndSettle();
    expect(find.text('Αποσύνδεση'), findsWidgets);

    // Back on Home, the selected tab slides into view again.
    await tester.drag(scroll, const Offset(300, 0));
    await tester.pumpAndSettle();
    await tester.tap(_navLabel('Αρχική'));
    await tester.pumpAndSettle();
    expect(tester.getCenter(_navLabel('Αρχική')).dx, lessThan(360));
  });

  testWidgets('a wide screen shows every tab without sliding', (tester) async {
    await _startAndLogIn(tester, width: 800);
    expect(find.byKey(const Key('navScroll')), findsNothing);
    expect(_navLabel('Εξοπλισμός'), findsOneWidget);
  });

  testWidgets('a player sees only their own kit', (tester) async {
    await _startAndLogIn(tester);
    await _openTab(tester, 'Εξοπλισμός');

    expect(find.text('Έχει τώρα'), findsOneWidget);
    expect(find.text('Αντιανεμικό'), findsOneWidget);
    expect(find.text('Τσάντα'), findsOneWidget);
    expect(find.text('Μπλουζάκι προπόνησης'), findsOneWidget);
    // Someone else's socks and the admin tools are not there.
    expect(find.text('Κάλτσες'), findsNothing);
    expect(find.byKey(const Key('equipmentGive')), findsNothing);
    expect(find.byKey(const Key('tabByPlayer')), findsNothing);
  });

  testWidgets('a coach sees everyone but cannot hand out', (tester) async {
    final container = await _startAndLogIn(tester);
    _setLevel(container, PermissionLevel.coach);
    await _openTab(tester, 'Εξοπλισμός');

    expect(find.byKey(const Key('tabByPlayer')), findsOneWidget);
    expect(find.byKey(const Key('equipmentGive')), findsNothing);
    expect(find.byKey(const Key('equipmentItemsButton')), findsNothing);
    expect(find.text('Πέτρος Ανδρέου'), findsOneWidget);
    expect(find.text('Αντιανεμικό, Κάλτσες ×3'), findsOneWidget);
  });

  testWidgets('the admin creates an item and hands it to several players', (
    tester,
  ) async {
    final container = await _startAndLogIn(tester);
    _setLevel(container, PermissionLevel.admin);
    await _openTab(tester, 'Εξοπλισμός');

    // New kind of kit.
    await tester.tap(find.byKey(const Key('equipmentItemsButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Νέο είδος'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('equipmentItemName')),
      'Σορτσάκι',
    );
    await tester.tap(find.byKey(const Key('equipmentItemSave')));
    await tester.pumpAndSettle();
    expect(find.text('Σορτσάκι'), findsOneWidget);

    // An item someone has received is archived instead of deleted.
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('equipmentItem-eq2')),
        matching: find.byIcon(Icons.delete_outline_rounded),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Διαγραφή').last);
    await tester.pumpAndSettle();
    expect(find.text('Δεν δίνονται πια'), findsOneWidget);
    expect(find.text('Επαναφορά'), findsOneWidget);
    Navigator.of(tester.element(find.text('Είδη εξοπλισμού'))).pop();
    await tester.pump(const Duration(seconds: 10)); // let the snackbar go
    await tester.pumpAndSettle();

    // Hand the new item to two players at once.
    await tester.tap(find.byKey(const Key('equipmentGive')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('equipmentItem')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Σορτσάκι').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('equipmentSize')), 'M');
    for (final id in ['p1', 'p12']) {
      final box = find.byKey(Key('equipmentPlayer-$id'));
      await tester.ensureVisible(box);
      await tester.pumpAndSettle();
      await tester.tap(box);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.byKey(const Key('equipmentSave')));
    await tester.tap(find.byKey(const Key('equipmentSave')));
    await tester.pumpAndSettle();
    expect(find.text('Καταχωρίστηκε για 2 παίκτες'), findsOneWidget);

    // By player: the goalkeeper now has the bag and the shorts.
    expect(find.text('Σορτσάκι'), findsNWidgets(1));
    expect(find.text('Σορτσάκι, Τσάντα'), findsOneWidget);

    // By item: two players have the shorts.
    await tester.tap(find.byKey(const Key('tabByItem')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Σορτσάκι'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Σορτσάκι'),
          matching: find.byType(ExpansionTile),
        ),
        matching: find.text('Το έχουν 2 παίκτες'),
      ),
      findsOneWidget,
    );

    // A player's page: mark the shorts as returned.
    await tester.tap(find.byKey(const Key('tabByPlayer')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Αντώνης Σταύρου'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('equipmentGivePlayer')), findsOneWidget);
    await tester.tap(find.text('Σορτσάκι'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('equipmentToggleReturned')));
    await tester.pumpAndSettle();
    expect(find.text('Επιστράφηκαν'), findsOneWidget);
  });

  testWidgets('the admin has an equipment tile in management', (tester) async {
    final container = await _startAndLogIn(tester, width: 800);
    _setLevel(container, PermissionLevel.admin);
    await _openTab(tester, 'Προφίλ');
    await tester.scrollUntilVisible(find.text('Αποσύνδεση'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('manageEntry')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('tileEquipment')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tileEquipment')));
    await tester.pumpAndSettle();
    expect(find.text('Είδη εξοπλισμού'), findsOneWidget);
    expect(find.text('Αντιανεμικό'), findsOneWidget);
  });
}

Finder _navLabel(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.ensureVisible(_navLabel(label));
  await tester.pumpAndSettle();
  await tester.tap(_navLabel(label));
  await tester.pumpAndSettle();
}

Future<ProviderContainer> _startAndLogIn(
  WidgetTester tester, {
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width * 3, 844 * 3);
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
