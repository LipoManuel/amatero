import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import '../auth/auth_controller.dart';
import '../manage/manage_ui.dart';
import '../manage/trainings/presence_screen.dart';
import 'attendance_names.dart';
import 'my_stats_view.dart';
import 'planning_providers.dart';
import 'templates_screen.dart' show weekdayName;

String _pct(double? v) =>
    v == null ? '–' : '${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1)}%';

/// "Παίκτες" for coach/admin; "Τα στατιστικά μου" for everyone else.
class PlayersTab extends ConsumerWidget {
  const PlayersTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    if (user.can(AppAction.manageTrainings)) return const _CoachPlayersView();
    return const MyStatsView();
  }
}

/// Every metric of one player.
class StatsDetails extends StatelessWidget {
  const StatsDetails({super.key, required this.stats});

  final PlayerStats stats;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = stats;
    Widget tile(String label, String value, {Color? color}) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: context.text.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: color ?? AppColors.blue,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: context.text.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
    // Two columns; each tile grows with its text (no fixed aspect ratio).
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        final tiles = <Widget>[
          tile(
            '${l.statSeason} · ${l.attendedOfTotal(s.attended, s.sessionsTotal)}',
            _pct(s.attendancePct),
          ),
          tile(
            '${l.statLast4} · ${l.attendedOfTotal(s.last4Attended, s.last4Total)}',
            _pct(s.last4Pct),
            color: s.atRisk ? AppColors.danger : null,
          ),
          tile(l.statStreak, '${s.currentStreak}'),
          tile(
            l.statLastAbsence,
            s.lastAbsence == null
                ? '–'
                : context.formatNumericDate(s.lastAbsence!),
          ),
          tile(l.statResponseRate, _pct(s.responseRate)),
          tile(
            l.statNoShows,
            '${s.noShows}',
            color: s.noShows > 0 ? AppColors.danger : null,
          ),
          tile(l.statMatchesPlayed, '${s.matchesPlayed}'),
        ];
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [for (final t in tiles) SizedBox(width: width, child: t)],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Coach/admin
// ---------------------------------------------------------------------------

enum _CoachView { session, players, team, me }

class _CoachPlayersView extends ConsumerStatefulWidget {
  const _CoachPlayersView();

  @override
  ConsumerState<_CoachPlayersView> createState() => _CoachPlayersViewState();
}

class _CoachPlayersViewState extends ConsumerState<_CoachPlayersView> {
  var _view = _CoachView.session;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final user = ref.watch(authControllerProvider);
    // A coach/admin with a shirt number also sees their own statistics.
    final plays = user != null && countsInAttendance(user);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SegmentedButton<_CoachView>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: _CoachView.session,
                label: Text(l.playersViewSession),
              ),
              ButtonSegment(
                value: _CoachView.players,
                label: Text(l.playersViewPlayers),
              ),
              ButtonSegment(
                value: _CoachView.team,
                label: Text(l.playersViewTeam),
              ),
              if (plays)
                ButtonSegment(value: _CoachView.me, label: Text(l.tabMyStats)),
            ],
            selected: {_view},
            onSelectionChanged: (s) => setState(() => _view = s.first),
          ),
        ),
        Expanded(
          child: switch (_view) {
            _CoachView.session => const _SessionLists(),
            _CoachView.players => const _PlayerStatsList(),
            _CoachView.team => const _TeamView(),
            _CoachView.me => const MyStatsView(),
          },
        ),
      ],
    );
  }
}

/// Who's coming to a session, by answer, with reminder and presence.
class _SessionLists extends ConsumerStatefulWidget {
  const _SessionLists();

  @override
  ConsumerState<_SessionLists> createState() => _SessionListsState();
}

class _SessionListsState extends ConsumerState<_SessionLists> {
  String? _sessionId;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final sessions =
        ref.watch(sessionsProvider).value ?? const <TrainingSession>[];
    final now = DateTime.now();
    final choices = [
      ...upcomingSessionsOf(sessions, now).take(6),
      ...pastSessionsOf(sessions, now).take(6),
    ];
    if (choices.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [EmptyNote(l.noUpcomingSessions)],
      );
    }
    final session = choices.firstWhere(
      (s) => s.id == _sessionId,
      orElse: () => choices.first,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        DropdownButtonFormField<String>(
          initialValue: session.id,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.playersViewSession),
          items: [
            for (final s in choices)
              DropdownMenuItem(
                value: s.id,
                child: Text(
                  '${context.formatLongDate(s.start)} · ${context.formatTime(s.start)}'
                  '${s.cancelled ? ' · ${l.cancelled}' : ''}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) => setState(() => _sessionId = v),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              key: const Key('sendReminder'),
              onPressed: () => runGuarded(
                context,
                () => ref
                    .read(planningActionsProvider)
                    .sendReminder(
                      l.reminderTitle,
                      l.reminderBody(
                        '${context.formatLongDate(session.start)} ${context.formatTime(session.start)}',
                      ),
                    ),
                success: l.reminderPosted,
              ),
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(l.sendReminder),
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  pushForm<void>(context, PresenceScreen(session: session)),
              icon: const Icon(Icons.fact_check_outlined),
              label: Text(l.markPresence),
            ),
          ],
        ),
        AttendanceNameLists(session: session),
      ],
    );
  }
}

enum _Sort { name, season, last4 }

class _PlayerStatsList extends ConsumerStatefulWidget {
  const _PlayerStatsList();

  @override
  ConsumerState<_PlayerStatsList> createState() => _PlayerStatsListState();
}

class _PlayerStatsListState extends ConsumerState<_PlayerStatsList> {
  var _query = '';
  var _sort = _Sort.name;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AsyncValueView(
      value: ref.watch(playerStatsProvider),
      builder: (all) {
        final list =
            all
                .where(
                  (s) =>
                      _query.isEmpty ||
                      normalizeForSearch(
                        s.fullName,
                      ).contains(normalizeForSearch(_query)),
                )
                .toList()
              ..sort(switch (_sort) {
                _Sort.name => (a, b) => a.fullName.compareTo(b.fullName),
                _Sort.season => (a, b) => (b.attendancePct ?? -1).compareTo(
                  a.attendancePct ?? -1,
                ),
                _Sort.last4 => (a, b) => (b.last4Pct ?? -1).compareTo(
                  a.last4Pct ?? -1,
                ),
              });
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: l.teamSearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final (sort, label) in [
                  (_Sort.name, l.sortByName),
                  (_Sort.season, l.sortBySeason),
                  (_Sort.last4, l.sortByLast4),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _sort == sort,
                    onSelected: (_) => setState(() => _sort = sort),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (list.isEmpty) EmptyNote(l.noMembersFound),
            if (list.isNotEmpty)
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < list.length; i++) ...[
                      if (i > 0) const Divider(indent: 64),
                      ListTile(
                        onTap: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          showDragHandle: true,
                          builder: (_) => Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  list[i].fullName,
                                  style: context.text.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                StatsDetails(stats: list[i]),
                              ],
                            ),
                          ),
                        ),
                        leading: NumberAvatar(
                          number: list[i].shirtNumber ?? 0,
                          size: 36,
                        ),
                        title: Text(list[i].fullName),
                        subtitle: Text(
                          '${l.statSeason} ${_pct(list[i].attendancePct)} · '
                          '${l.sortByLast4} ${_pct(list[i].last4Pct)}',
                        ),
                        trailing: list[i].atRisk
                            ? const Icon(
                                Icons.warning_amber_rounded,
                                color: AppColors.danger,
                              )
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TeamView extends ConsumerWidget {
  const _TeamView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final players =
        ref.watch(playerStatsProvider).value ?? const <PlayerStats>[];
    return AsyncValueView(
      value: ref.watch(teamSessionStatsProvider),
      builder: (sessions) {
        if (sessions.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [EmptyNote(l.noStatsYet)],
          );
        }
        final avg =
            sessions.fold<double>(0, (s, x) => s + x.present) / sessions.length;
        final expected = sessions.last.expected;

        // Weekly trend (last 8 weeks).
        final weeks = <DateTime, List<double>>{};
        for (final s in sessions) {
          final d = DateUtils.dateOnly(s.startsAt);
          final monday = DateTime(d.year, d.month, d.day - d.weekday + 1);
          weeks.putIfAbsent(monday, () => []).add(s.pct ?? 0);
        }
        final weekly = weeks.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key));
        final lastWeeks = weekly.length > 8
            ? weekly.sublist(weekly.length - 8)
            : weekly;

        // By weekday.
        final byDay = <int, List<double>>{};
        for (final s in sessions) {
          byDay.putIfAbsent(s.weekday, () => []).add(s.pct ?? 0);
        }
        final days = byDay.keys.toList()..sort();

        final leaders = [...players]
          ..sort(
            (a, b) => (b.attendancePct ?? -1).compareTo(a.attendancePct ?? -1),
          );
        final atRisk = players.where((p) => p.atRisk).toList();
        double mean(List<double> v) =>
            v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            PaddedCard(
              child: Row(
                children: [
                  Text(
                    avg.toStringAsFixed(1),
                    style: context.text.displaySmall?.copyWith(
                      color: AppColors.blue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(' / $expected', style: context.text.titleMedium),
                  const SizedBox(width: 12),
                  Expanded(child: Text(l.teamAverage)),
                ],
              ),
            ),
            SectionHeader(title: l.weeklyTrend),
            PaddedCard(
              child: _Bars(
                values: [for (final w in lastWeeks) mean(w.value)],
                labels: [
                  for (final w in lastWeeks) '${w.key.day}/${w.key.month}',
                ],
              ),
            ),
            SectionHeader(title: l.byWeekday),
            PaddedCard(
              child: _Bars(
                values: [for (final d in days) mean(byDay[d]!)],
                labels: [
                  for (final d in days) weekdayName(context, d).substring(0, 3),
                ],
              ),
            ),
            SectionHeader(title: l.leaderboard),
            Card(
              child: Column(
                children: [
                  for (final (i, p) in leaders.take(5).indexed)
                    ListTile(
                      dense: true,
                      leading: Text(
                        '${i + 1}.',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      title: Text(p.fullName),
                      trailing: Text(
                        _pct(p.attendancePct),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
            ),
            SectionHeader(title: l.atRisk),
            if (atRisk.isEmpty)
              EmptyNote(l.nobodyAtRisk)
            else
              Card(
                child: Column(
                  children: [
                    for (final p in atRisk)
                      ListTile(
                        dense: true,
                        leading: const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.danger,
                        ),
                        title: Text(p.fullName),
                        trailing: Text(_pct(p.last4Pct)),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Simple percentage bars (0–100).
class _Bars extends StatelessWidget {
  const _Bars({required this.values, required this.labels});

  final List<double> values;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${values[i].round()}%',
                      style: context.text.labelSmall,
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 90 * (values[i].clamp(0, 100) / 100) + 2,
                      decoration: BoxDecoration(
                        color: values[i] < 50
                            ? AppColors.danger
                            : AppColors.blue,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: context.text.labelSmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
