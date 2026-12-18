import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../core/permissions/permissions.dart';
import '../../core/router/app_router.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'member_tiles.dart';
import 'squad_player_card.dart';

enum TeamFilter { all, staff, players }

/// How the Team screen shows players: tiles in a list, or player cards in a
/// grid.
enum TeamView { list, cards }

/// The chosen [TeamView]. Kept while the app runs, so it stays the same when
/// moving between tabs.
final teamViewProvider = NotifierProvider<TeamViewController, TeamView>(
  TeamViewController.new,
);

class TeamViewController extends Notifier<TeamView> {
  @override
  TeamView build() => TeamView.list;

  void toggle() =>
      state = state == TeamView.list ? TeamView.cards : TeamView.list;
}

class TeamScreen extends ConsumerStatefulWidget {
  const TeamScreen({super.key});

  @override
  ConsumerState<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends ConsumerState<TeamScreen> {
  var _query = '';
  var _filter = TeamFilter.all;

  bool _matches(Member m) =>
      _query.isEmpty ||
      normalizeForSearch(m.fullName).contains(normalizeForSearch(_query));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cards = ref.watch(cardsProvider).value ?? const <CardRecord>[];
    final user = ref.watch(authControllerProvider);
    final view = ref.watch(teamViewProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.navTeam),
        actions: [
          IconButton(
            key: const Key('teamViewToggle'),
            tooltip: view == TeamView.list ? l.teamViewCards : l.teamViewList,
            icon: Icon(
              view == TeamView.list
                  ? Icons.grid_view_rounded
                  : Icons.view_list_rounded,
            ),
            onPressed: () => ref.read(teamViewProvider.notifier).toggle(),
          ),
          if (user != null && user.can(AppAction.managePlayers))
            IconButton(
              tooltip: l.manage,
              icon: const Icon(Icons.manage_accounts_outlined),
              onPressed: () => context.push(AppRoutes.manageMembers),
            ),
        ],
      ),
      body: AsyncValueView(
        value: ref.watch(membersProvider),
        builder: (members) {
          final visible = members.where(_matches).toList();
          final staff = visible.where((m) => !m.isPlayer).toList();
          final players = visible.where((m) => m.isPlayer).toList();
          final showStaff = _filter != TeamFilter.players && staff.isNotEmpty;
          final showPlayers = _filter != TeamFilter.staff && players.isNotEmpty;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              TextField(
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  hintText: l.teamSearchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<TeamFilter>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: TeamFilter.all,
                    label: Text(l.filterAll),
                  ),
                  ButtonSegment(
                    value: TeamFilter.staff,
                    label: Text(l.filterStaff),
                  ),
                  ButtonSegment(
                    value: TeamFilter.players,
                    label: Text(l.filterPlayers),
                  ),
                ],
                selected: {_filter},
                onSelectionChanged: (s) => setState(() => _filter = s.first),
              ),
              if (!showStaff && !showPlayers) ...[
                const SizedBox(height: 24),
                EmptyNote(l.noMembersFound),
              ],
              if (showStaff) ...[
                SectionHeader(title: l.sectionStaff),
                _TileGroup(
                  children: [for (final m in staff) StaffTile(member: m)],
                ),
              ],
              if (showPlayers) ...[
                for (final line in PositionGroup.values)
                  ..._playerGroup(
                    line.label(l),
                    players.where((p) => p.position?.group == line),
                    cards,
                    view,
                  ),
                ..._playerGroup(
                  l.positionNone,
                  players.where((p) => p.position == null),
                  cards,
                  view,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  List<Widget> _playerGroup(
    String title,
    Iterable<Member> members,
    List<CardRecord> cards,
    TeamView view,
  ) {
    final group = members.toList()
      ..sort((a, b) => a.shirtNumber!.compareTo(b.shirtNumber!));
    if (group.isEmpty) return const [];
    return [
      SectionHeader(title: title),
      if (view == TeamView.cards)
        _CardGrid(
          children: [
            for (final p in group)
              SquadPlayerCard(member: p, cards: cardCountsOf(p.id, cards)),
          ],
        )
      else
        _TileGroup(
          children: [
            for (final p in group)
              PlayerTile(member: p, cards: cardCountsOf(p.id, cards)),
          ],
        ),
    ];
  }
}

/// A card with dividers between its tiles.
class _TileGroup extends StatelessWidget {
  const _TileGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: 72),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Player cards side by side, as many per row as fit (at least two), and
/// onto more rows when they don't.
class _CardGrid extends StatelessWidget {
  const _CardGrid({required this.children});

  final List<Widget> children;

  /// Cards get narrower than this before another one is added to the row.
  static const maxCardWidth = 220.0;
  static const gap = 12.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final perRow = math.max(
          2,
          ((width + gap) / (maxCardWidth + gap)).ceil(),
        );
        final cardWidth = (width - gap * (perRow - 1)) / perRow;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children)
              SizedBox(width: cardWidth, child: child),
          ],
        );
      },
    );
  }
}
