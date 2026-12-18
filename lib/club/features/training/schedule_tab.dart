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
import '../manage/trainings/training_form_screen.dart';
import '../../shared/calendar_export.dart';
import '../../shared/widgets/rsvp_choice.dart';
import 'session_actions.dart';
import 'templates_screen.dart';
import 'training_widgets.dart';

enum _ScheduleView { week, month }

/// "Πρόγραμμα": a swipeable week, or a list grouped by month. Coaches and
/// admins can add, move, cancel and delete sessions and manage the weekly
/// slots; everyone else sees the same schedule read-only.
class ScheduleTab extends ConsumerStatefulWidget {
  const ScheduleTab({super.key});

  @override
  ConsumerState<ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends ConsumerState<ScheduleTab> {
  static const _initialPage = 500;
  final _pages = PageController(initialPage: _initialPage);
  var _view = _ScheduleView.week;
  var _weekOffset = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  DateTime get _thisMonday {
    final today = DateUtils.dateOnly(DateTime.now());
    return DateTime(today.year, today.month, today.day - today.weekday + 1);
  }

  DateTime _mondayAt(int offset) => DateTime(
    _thisMonday.year,
    _thisMonday.month,
    _thisMonday.day + 7 * offset,
  );

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final canManage = user.can(AppAction.manageTrainings);

    return AsyncValueView(
      value: ref.watch(sessionsProvider),
      builder: (sessions) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<_ScheduleView>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: _ScheduleView.week,
                        label: Text(l.viewWeek),
                      ),
                      ButtonSegment(
                        value: _ScheduleView.month,
                        label: Text(l.viewMonth),
                      ),
                    ],
                    selected: {_view},
                    onSelectionChanged: (s) => setState(() => _view = s.first),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  key: const Key('exportSchedule'),
                  tooltip: l.exportAllIcs,
                  onPressed: () => exportToCalendar(
                    context,
                    upcomingSessionsOf(sessions, DateTime.now()),
                    fileName: 'asteras-programma.ics',
                  ),
                  icon: const Icon(Icons.event_available_outlined),
                ),
                if (canManage) ...[
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    key: const Key('weeklyTemplates'),
                    tooltip: l.weeklyTemplates,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TemplatesScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.event_repeat_rounded),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filled(
                    key: const Key('newSession'),
                    tooltip: l.trainingNew,
                    onPressed: () =>
                        pushForm<void>(context, const TrainingFormScreen()),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _view == _ScheduleView.week
                ? _weekView(context, sessions, user)
                : _monthView(context, sessions, user),
          ),
        ],
      ),
    );
  }

  Widget _weekView(
    BuildContext context,
    List<TrainingSession> sessions,
    Member user,
  ) {
    final l = context.l10n;
    final monday = _mondayAt(_weekOffset);
    final sunday = DateTime(monday.year, monday.month, monday.day + 6);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              IconButton(
                onPressed: () => _pages.previousPage(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                ),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      l.weekRange(
                        context.formatShortDate(monday),
                        context.formatShortDate(sunday),
                      ),
                      style: context.text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (_weekOffset != 0)
                      TextButton(
                        onPressed: () => _pages.animateToPage(
                          _initialPage,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        ),
                        child: Text(l.thisWeek),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _pages.nextPage(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                ),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _pages,
            onPageChanged: (page) =>
                setState(() => _weekOffset = page - _initialPage),
            itemBuilder: (context, page) {
              final start = _mondayAt(page - _initialPage);
              final end = DateTime(start.year, start.month, start.day + 7);
              final inWeek =
                  sessions
                      .where(
                        (s) =>
                            !s.start.isBefore(start) && s.start.isBefore(end),
                      )
                      .toList()
                    ..sort((a, b) => a.start.compareTo(b.start));
              return _SessionList(
                sessions: inWeek,
                user: user,
                empty: l.noSessionsThisWeek,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _monthView(
    BuildContext context,
    List<TrainingSession> sessions,
    Member user,
  ) {
    final l = context.l10n;
    final from = DateTime.now().subtract(const Duration(days: 31));
    final list = sessions.where((s) => s.start.isAfter(from)).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    if (list.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [EmptyNote(l.noUpcomingSessions)],
      );
    }
    final byMonth = <DateTime, List<TrainingSession>>{};
    for (final s in list) {
      byMonth
          .putIfAbsent(DateTime(s.start.year, s.start.month), () => [])
          .add(s);
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        for (final entry in byMonth.entries) ...[
          SectionHeader(title: _monthTitle(entry.key, locale)),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < entry.value.length; i++) ...[
                  if (i > 0) const Divider(indent: 16, endIndent: 16),
                  _MonthRow(
                    session: entry.value[i],
                    canManage: user.can(AppAction.manageTrainings),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  String _monthTitle(DateTime month, String locale) {
    final text = MaterialLocalizations.of(context).formatMonthYear(month);
    return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
  }
}

class _SessionList extends ConsumerWidget {
  const _SessionList({
    required this.sessions,
    required this.user,
    required this.empty,
  });

  final List<TrainingSession> sessions;
  final Member user;
  final String empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendance =
        ref.watch(attendanceProvider).value ?? const <Attendance>[];
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    if (sessions.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [EmptyNote(empty)],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: sessions.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => SessionCard(
        session: sessions[i],
        user: user,
        members: members,
        attendance: attendance,
      ),
    );
  }
}

class _MonthRow extends ConsumerWidget {
  const _MonthRow({required this.session, required this.canManage});

  final TrainingSession session;
  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(authControllerProvider);
    final mine = user == null || !countsInAttendance(user)
        ? null
        : (ref.watch(attendanceProvider).value ?? const <Attendance>[])
              .where((a) => a.sessionId == session.id && a.memberId == user.id)
              .firstOrNull;
    final past = session.end.isBefore(DateTime.now());
    final strike = session.cancelled ? TextDecoration.lineThrough : null;
    return ListTile(
      title: Text(
        '${context.formatLongDate(session.start)} · ${context.formatTime(session.start)}',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          decoration: strike,
          color: past ? AppColors.muted : null,
        ),
      ),
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            session.focus.isEmpty
                ? session.place
                : '${session.focus} · ${session.place}',
            style: TextStyle(decoration: strike),
          ),
          if (user != null && countsInAttendance(user) && !session.cancelled)
            AnswerBadge(
              response: mine?.response ?? RsvpResponse.none,
              lateEta: mine?.lateEta,
            ),
          if (session.moved && session.originalStart != null)
            Pill(label: movedLabel(context, session), color: AppColors.blue),
          if (session.cancelled)
            Pill(
              label: (session.cancelReason ?? '').isEmpty
                  ? l.cancelled
                  : l.cancelledWithReason(session.cancelReason!),
              color: AppColors.danger,
            ),
        ],
      ),
      trailing: canManage ? SessionCoachMenu(session: session) : null,
    );
  }
}
