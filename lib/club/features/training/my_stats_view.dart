import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'planning_providers.dart';

String _pct(double? v) =>
    v == null ? '–' : '${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1)}%';

/// How one season session looks in the heatmap.
enum DayMark { present, absent, excused, cancelled, upcoming }

/// Pure: my mark for every session of the season, oldest first.
List<(TrainingSession, DayMark)> seasonMarks(
  List<TrainingSession> sessions,
  List<Attendance> myRows,
  String memberId,
  DateTime now,
) {
  final seasonStart = DateTime(now.month >= 7 ? now.year : now.year - 1, 7);
  final list = sessions.where((s) => !s.start.isBefore(seasonStart)).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  return [
    for (final s in list)
      (
        s,
        () {
          if (s.cancelled) return DayMark.cancelled;
          if (s.end.isAfter(now)) return DayMark.upcoming;
          final a = myRows
              .where((a) => a.sessionId == s.id && a.memberId == memberId)
              .firstOrNull;
          if (a?.present == true) return DayMark.present;
          if (a?.response == RsvpResponse.no) return DayMark.excused;
          return DayMark.absent;
        }(),
      ),
  ];
}

/// Longest run of consecutive "present" among past, held sessions.
int bestStreak(List<(TrainingSession, DayMark)> marks) {
  var best = 0;
  var run = 0;
  for (final (_, m) in marks) {
    if (m == DayMark.cancelled || m == DayMark.upcoming) continue;
    run = m == DayMark.present ? run + 1 : 0;
    if (run > best) best = run;
  }
  return best;
}

/// A month with at least 4 held sessions, all attended.
bool hasFullMonth(List<(TrainingSession, DayMark)> marks) {
  final byMonth = <DateTime, List<DayMark>>{};
  for (final (s, m) in marks) {
    if (m == DayMark.cancelled || m == DayMark.upcoming) continue;
    byMonth.putIfAbsent(DateTime(s.start.year, s.start.month), () => []).add(m);
  }
  return byMonth.values.any(
    (v) => v.length >= 4 && v.every((m) => m == DayMark.present),
  );
}

/// "Τα στατιστικά μου": only the signed-in member's own data (plus the team
/// average as a single number).
class MyStatsView extends ConsumerWidget {
  const MyStatsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    if (!countsInAttendance(user)) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [EmptyNote(l.notAPlayerStats)],
      );
    }
    final team = ref.watch(teamAverageProvider).value ?? const TeamAverage();
    final sessions =
        ref.watch(sessionsProvider).value ?? const <TrainingSession>[];
    final rows = ref.watch(attendanceProvider).value ?? const <Attendance>[];
    final cards = (ref.watch(cardsProvider).value ?? const <CardRecord>[])
        .where((c) => c.memberId == user.id);
    final me =
        (ref.watch(membersProvider).value ?? const <Member>[])
            .where((m) => m.id == user.id)
            .firstOrNull ??
        user;

    return AsyncValueView(
      value: ref.watch(myStatsProvider),
      builder: (stats) {
        if (stats == null || stats.sessionsTotal == 0) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [EmptyNote(l.noStatsYet)],
          );
        }
        final marks = seasonMarks(sessions, rows, user.id, DateTime.now());
        final best = bestStreak(marks);
        final badges = <(IconData, String)>[
          if (best >= 10)
            (Icons.local_fire_department_rounded, l.badgeStreak10),
          if (hasFullMonth(marks))
            (Icons.calendar_month_rounded, l.badgeFullMonth),
          if (stats.sessionsTotal >= 5 && (stats.responseRate ?? 0) >= 90)
            (Icons.mark_chat_read_outlined, l.badgeAlwaysAnswers),
          if (stats.attended >= 30)
            (Icons.fitness_center_rounded, l.badgeIronMan),
        ];
        final yellows = cards.where((c) => c.type == CardType.yellow).length;
        final reds = cards.where((c) => c.type == CardType.red).length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: _BigStat(
                    label:
                        '${l.statSeason} · ${l.attendedOfTotal(stats.attended, stats.sessionsTotal)}',
                    value: _pct(stats.attendancePct),
                    compare: l.teamComparison(_pct(team.seasonPct)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BigStat(
                    label: l.statLast4,
                    value: _pct(stats.last4Pct),
                    compare: l.teamComparison(_pct(team.last4Pct)),
                    warn: stats.atRisk,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _StatGrid(
              items: [
                (l.statStreak, '${stats.currentStreak}'),
                (l.bestStreak, '$best'),
                (l.statResponseRate, _pct(stats.responseRate)),
                (l.statNoShows, '${stats.noShows}'),
                (l.statMatchesPlayed, '${stats.matchesPlayed}'),
                (l.myGoalsAssists, '${me.goals} / ${me.assists}'),
                (l.statCards, '$yellows 🟨  $reds 🟥'),
                (
                  l.statLastAbsence,
                  stats.lastAbsence == null
                      ? '–'
                      : context.formatNumericDate(stats.lastAbsence!),
                ),
              ],
            ),
            SectionHeader(title: l.mySeason),
            PaddedCard(child: _Heatmap(marks: marks)),
            SectionHeader(title: l.badgesTitle),
            if (badges.isEmpty)
              EmptyNote(l.noBadgesYet)
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (icon, text) in badges)
                    Chip(
                      avatar: Icon(icon, color: AppColors.red, size: 18),
                      label: Text(text),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _BigStat extends StatelessWidget {
  const _BigStat({
    required this.label,
    required this.value,
    required this.compare,
    this.warn = false,
  });

  final String label;
  final String value;
  final String compare;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return PaddedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: context.text.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: warn ? AppColors.danger : AppColors.blue,
            ),
          ),
          Text(label, style: context.text.bodySmall),
          const SizedBox(height: 2),
          Text(
            compare,
            style: context.text.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.items});

  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (label, value) in items)
              SizedBox(
                width: width,
                child: Container(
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
                        style: context.text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        label,
                        style: context.text.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One square per session of the season, grouped by month.
class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.marks});

  final List<(TrainingSession, DayMark)> marks;

  static Color colorOf(DayMark m) => switch (m) {
    DayMark.present => AppColors.success,
    DayMark.absent => AppColors.danger,
    DayMark.excused => AppColors.yellowCard,
    DayMark.cancelled => AppColors.neutral,
    DayMark.upcoming => AppColors.white,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final byMonth = <DateTime, List<(TrainingSession, DayMark)>>{};
    for (final entry in marks) {
      byMonth
          .putIfAbsent(
            DateTime(entry.$1.start.year, entry.$1.start.month),
            () => [],
          )
          .add(entry);
    }
    final months = MaterialLocalizations.of(context);
    Widget legend(DayMark m, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Square(color: colorOf(m), outlined: m == DayMark.upcoming),
        const SizedBox(width: 4),
        Text(text, style: context.text.bodySmall),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in byMonth.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 64,
                  child: Text(
                    months.formatMonthYear(entry.key).split(' ').first,
                    style: context.text.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final (s, m) in entry.value)
                        Tooltip(
                          message:
                              '${context.formatShortDate(s.start)} · ${switch (m) {
                                DayMark.present => l.legendPresent,
                                DayMark.absent => l.legendAbsent,
                                DayMark.excused => l.legendExcused,
                                DayMark.cancelled => l.legendCancelled,
                                DayMark.upcoming => l.legendUpcoming,
                              }}',
                          child: _Square(
                            color: colorOf(m),
                            outlined: m == DayMark.upcoming,
                            label: '${s.start.day}',
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            legend(DayMark.present, l.legendPresent),
            legend(DayMark.absent, l.legendAbsent),
            legend(DayMark.excused, l.legendExcused),
            legend(DayMark.cancelled, l.legendCancelled),
            legend(DayMark.upcoming, l.legendUpcoming),
          ],
        ),
      ],
    );
  }
}

class _Square extends StatelessWidget {
  const _Square({required this.color, this.outlined = false, this.label});

  final Color color;
  final bool outlined;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: label == null ? 14 : 24,
      height: label == null ? 14 : 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
        border: outlined
            ? Border.all(color: AppColors.border, width: 1.5)
            : null,
      ),
      child: label == null
          ? null
          : Text(
              label!,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: outlined || color == AppColors.yellowCard
                    ? AppColors.text
                    : AppColors.white,
              ),
            ),
    );
  }
}
