import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/permissions/permissions.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/announcement_tile.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/crest.dart';
import '../../shared/widgets/next_match_card.dart';
import '../auth/auth_controller.dart';
import 'next_training_card.dart';
import '../../core/club_context.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: 16,
        title: Row(
          children: [
            const Crest(size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ourClubName().toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium?.copyWith(
                      color: AppColors.blue,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    l.homeGreeting(user.firstName, user.title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: const [_AnnouncementsBell(), SizedBox(width: 8)],
      ),
      body: const Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          children: [
            Expanded(flex: 1, child: _NextMatchSection()),
            SizedBox(height: 16),
            Expanded(flex: 2, child: _NextTrainingSection()),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementsBell extends ConsumerWidget {
  const _AnnouncementsBell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcements = ref.watch(announcementsProvider).value ?? const [];
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final recent = announcements
        .where((a) => a.createdAt.isAfter(weekAgo))
        .length;

    return IconButton(
      tooltip: context.l10n.announcements,
      onPressed: () => showAnnouncementsSheet(context, announcements),
      icon: Badge(
        isLabelVisible: recent > 0,
        backgroundColor: AppColors.red,
        label: Text('$recent'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

class _NextMatchSection extends ConsumerWidget {
  const _NextMatchSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncValueView(
      value: ref.watch(matchesProvider),
      builder: (matches) {
        final next = nextMatchOf(matches);
        if (next == null) return EmptyNote(context.l10n.noUpcomingMatch);
        final user = ref.watch(authControllerProvider);
        return NextMatchCard(
          key: const Key('nextMatchCard'),
          match: next,
          onTap: () => context.go(AppRoutes.matches),
          footer:
              user != null &&
                  countsInAttendance(user) &&
                  user.can(AppAction.rsvp)
              ? _MyMatchAnswer(match: next, memberId: user.id)
              : null,
        );
      },
    );
  }
}

class _NextTrainingSection extends ConsumerWidget {
  const _NextTrainingSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    return AsyncValueView(
      value: ref.watch(sessionsProvider),
      builder: (sessions) {
        final upcoming = upcomingSessionsOf(sessions, DateTime.now());
        if (upcoming.isEmpty) {
          return EmptyNote(context.l10n.noUpcomingTraining);
        }
        return NextTrainingCard(
          key: const Key('nextTrainingCard'),
          session: upcoming.first,
          user: user,
        );
      },
    );
  }
}

/// "Η απάντησή σου: Έρχομαι", or a prompt to answer, on the next match card.
class _MyMatchAnswer extends ConsumerWidget {
  const _MyMatchAnswer({required this.match, required this.memberId});

  final FootballMatch match;
  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final rows =
        ref.watch(matchAttendanceProvider).value ?? const <MatchAttendance>[];
    final response = matchResponseOf(match.id, memberId, rows);
    return MatchCardNote(
      key: const Key('homeMatchAnswer'),
      icon: switch (response) {
        RsvpResponse.none => Icons.touch_app_outlined,
        RsvpResponse.no => Icons.cancel_outlined,
        _ => Icons.check_circle_rounded,
      },
      text: switch (response) {
        RsvpResponse.none => l.matchRsvpPrompt,
        RsvpResponse.no => l.matchMyAnswer(l.answerNo),
        _ => l.matchMyAnswer(l.answerYes),
      },
      showChevron: true,
    );
  }
}
