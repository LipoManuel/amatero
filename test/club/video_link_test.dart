import 'package:amatero/club/app.dart';
import 'package:amatero/club/data/models/member.dart';
import 'package:amatero/club/features/auth/auth_controller.dart';
import 'package:amatero/club/shared/external_links.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _watch = 'https://www.youtube.com/watch?v=dQw4w9WgXcQ';

void main() {
  test('video links: every YouTube form becomes the watch URL', () {
    for (final raw in [
      'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      'https://youtu.be/dQw4w9WgXcQ?si=abc',
      'https://m.youtube.com/watch?v=dQw4w9WgXcQ&t=30',
      'https://www.youtube.com/shorts/dQw4w9WgXcQ',
      'youtube.com/watch?v=dQw4w9WgXcQ',
      '  youtu.be/dQw4w9WgXcQ  ',
    ]) {
      expect(videoUriOf(raw).toString(), _watch, reason: raw);
    }
  });

  test('other links are still opened as typed', () {
    expect(
      videoUriOf('https://vimeo.com/123').toString(),
      'https://vimeo.com/123',
    );
    expect(
      videoUriOf('example.com/clip').toString(),
      'https://example.com/clip',
    );
    expect(videoUriOf(''), isNull);
    expect(videoUriOf(null), isNull);
  });

  testWidgets('a player can open the video from the list and the details', (
    tester,
  ) async {
    final opened = <Uri>[];
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          urlOpenerProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return true;
          }),
        ],
        child: const ClubApp(useGoogleFonts: false),
      ),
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
    ProviderScope.containerOf(tester.element(find.byType(ClubApp)))
        .read(authControllerProvider.notifier)
        .debugSetLevel(PermissionLevel.player);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Προπονήσεις'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tabExercises')));
    await tester.pumpAndSettle();

    // 1. The ▶ thumbnail in the list opens the video (not the details).
    await tester.tap(find.byKey(const Key('playVideo-ex2')));
    await tester.pumpAndSettle();
    expect(opened.map((u) => u.toString()), [_watch]);
    expect(find.byKey(const Key('watchVideo')), findsNothing);

    // 2. The details page has a "Δες το βίντεο" button.
    await tester.tap(find.text('Rondo 5 εναντίον 2'));
    await tester.pumpAndSettle();
    expect(find.text('Δες το βίντεο'), findsOneWidget);
    await tester.tap(find.byKey(const Key('watchVideo')));
    await tester.pumpAndSettle();
    expect(opened.map((u) => u.toString()), [_watch, _watch]);
  });
}
