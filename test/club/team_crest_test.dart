import 'dart:convert';

import 'package:amatero/club/data/data_providers.dart';
import 'package:amatero/club/data/models/models.dart';
import 'package:amatero/club/data/repositories/mock_repository.dart';
import 'package:amatero/club/shared/widgets/crest.dart';
import 'package:amatero/club/shared/widgets/team_crest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Team crests (migration 0012): the admin uploads an image per team and it
// is shown wherever the team appears.

/// A 1×1 transparent PNG.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

void main() {
  test('an uploaded crest is saved on the team', () async {
    final repo = MockRepository(DateTime.now());
    final team = (await repo.fetchTeams()).firstWhere((t) => !t.isUs);
    expect(team.crestUrl, isNull);

    final url = await repo.uploadTeamCrest(_png, 'logo.png');
    expect(url, startsWith('data:image/png'));
    await repo.saveTeam(Team(id: team.id, name: team.name, crestUrl: url));
    final saved = (await repo.fetchTeams()).firstWhere((t) => t.id == team.id);
    expect(saved.crestUrl, url);

    // A new team can have a crest from the start.
    await repo.saveTeam(Team(id: '', name: 'Νέα ομάδα', crestUrl: url));
    final created = (await repo.fetchTeams()).firstWhere(
      (t) => t.name == 'Νέα ομάδα',
    );
    expect(created.crestUrl, url);

    // Removing it brings back the initial.
    await repo.saveTeam(Team(id: team.id, name: team.name));
    final removed = (await repo.fetchTeams()).firstWhere(
      (t) => t.id == team.id,
    );
    expect(removed.crestUrl, isNull);
  });

  testWidgets('TeamCrest shows our crest, an uploaded image or the initial', (
    tester,
  ) async {
    final crestUrl = Uri.dataFromBytes(_png, mimeType: 'image/png').toString();
    final teams = [
      const Team(id: 'us', name: 'Αστέρας Ιτέας', isUs: true),
      Team(id: 'a', name: 'Ομάδα Α', crestUrl: crestUrl),
      const Team(id: 'b', name: 'Ομάδα Β'),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [teamsProvider.overrideWith((ref) async => teams)],
        child: const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TeamCrest(key: Key('us'), teamId: 'us', name: 'Αστέρας'),
                TeamCrest(key: Key('a'), teamId: 'a', name: 'Ομάδα Α'),
                // Found by name when the id is unknown (old data).
                TeamCrest(key: Key('byName'), name: 'Ομάδα Α'),
                TeamCrest(key: Key('b'), teamId: 'b', name: 'Ομάδα Β'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    Finder inside(String key, Type type) =>
        find.descendant(of: find.byKey(Key(key)), matching: find.byType(type));

    expect(inside('us', Crest), findsOneWidget);
    expect(inside('a', TeamCrestImage), findsOneWidget);
    expect(inside('byName', TeamCrestImage), findsOneWidget);
    expect(inside('b', OpponentCrest), findsOneWidget);
    expect(inside('b', TeamCrestImage), findsNothing);
  });
}
