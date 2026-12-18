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
import '../../shared/widgets/next_match_card.dart';
import '../auth/auth_controller.dart';
import 'card_form_sheet.dart';
import 'cards_log.dart';
import 'cup_view.dart';
import 'match_rsvp_card.dart';
import 'results_list.dart';
import 'round_results.dart';
import 'standings_table.dart';

class MatchesScreen extends ConsumerStatefulWidget {
  const MatchesScreen({super.key});

  @override
  ConsumerState<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends ConsumerState<MatchesScreen> {
  var _competition = Competition.league;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final cards = ref.watch(cardsProvider).value ?? const <CardRecord>[];
    final squadCalls =
        ref.watch(squadCallsProvider).value ?? const <SquadCall>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(l.navMatches),
        actions: [
          if (canOpenManagement(user.permissionLevel))
            IconButton(
              tooltip: l.manage,
              icon: const Icon(Icons.edit_calendar_outlined),
              onPressed: () => context.push(AppRoutes.manageMatches),
            ),
        ],
      ),
      body: AsyncValueView(
        value: ref.watch(matchesProvider),
        builder: (matches) {
          final ofCompetition = matches
              .where((m) => m.competition == _competition)
              .toList();
          final next = nextMatchOf(ofCompetition);
          final matchIds = ofCompetition.map((m) => m.id).toSet();
          final competitionCards = cards
              .where((c) => matchIds.contains(c.matchId))
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              SegmentedButton<Competition>(
                showSelectedIcon: false,
                segments: [
                  for (final c in Competition.values)
                    ButtonSegment(value: c, label: Text(c.label(l))),
                ],
                selected: {_competition},
                onSelectionChanged: (s) =>
                    setState(() => _competition = s.first),
              ),
              SectionHeader(title: l.nextMatch),
              if (next == null)
                EmptyNote(l.noUpcomingMatch)
              else
                NextMatchCard(
                  match: next,
                  onTap: next.squadPublished || user.can(AppAction.pickSquad)
                      ? () => context.push(AppRoutes.lineup(next.id))
                      : null,
                  footer: countsInAttendance(user)
                      ? _squadStatus(context, next, user, squadCalls)
                      : null,
                ),
              if (next != null) MatchRsvpCard(match: next, user: user),
              if (_competition == Competition.league) ...[
                SectionHeader(title: l.standings),
                StandingsTable(rows: watchLeagueTable(ref)),
                SectionHeader(title: l.results),
                ResultsList(
                  matches: ofCompetition.where((m) => m.isPlayed).toList()
                    ..sort((a, b) => b.kickoff.compareTo(a.kickoff)),
                ),
                const RoundResults(),
              ] else
                CupView(matches: ofCompetition),
              SectionHeader(
                title: l.teamCards,
                trailing: user.can(AppAction.recordCards)
                    ? FilledButton.tonalIcon(
                        onPressed: () => showCardFormSheet(
                          context,
                          players: members.where((m) => m.isPlayer).toList(),
                          matches: matches.where((m) => m.isPlayed).toList()
                            ..sort((a, b) => b.kickoff.compareTo(a.kickoff)),
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(l.addCard),
                      )
                    : null,
              ),
              CardsLog(
                cards: competitionCards,
                members: members,
                matches: matches,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _squadStatus(
    BuildContext context,
    FootballMatch match,
    Member user,
    List<SquadCall> calls,
  ) {
    final l = context.l10n;
    final call = calls.where((c) => c.matchId == match.id && c.published);
    if (call.isEmpty) {
      return MatchCardNote(
        icon: Icons.hourglass_empty_rounded,
        text: l.squadNotAnnounced,
      );
    }
    final selected = call.first.memberIds.contains(user.id);
    final starts = call.first.lineup.containsKey(user.id);
    return MatchCardNote(
      icon: selected ? Icons.check_circle_rounded : Icons.info_outline_rounded,
      text: starts
          ? l.lineupYouStart
          : selected
          ? l.inSquad
          : l.notInSquad,
      showChevron: true,
    );
  }
}
