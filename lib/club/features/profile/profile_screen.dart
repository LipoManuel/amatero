import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/announcement_tile.dart';
import '../../shared/widgets/common.dart';
import '../../core/permissions/permissions.dart';
import '../auth/auth_controller.dart';
import '../manage/announcements/manage_announcements_screen.dart';
import '../matches/cards_log.dart';
import 'profile_header.dart';
import 'settings_section.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;

    final cards = ref.watch(cardsProvider).value ?? const <CardRecord>[];
    final myCards = cards.where((c) => c.memberId == user.id).toList();
    final counts = cardCountsOf(user.id, cards);
    final settings =
        ref.watch(clubSettingsProvider).value ?? const ClubSettings();
    final announcements =
        ref.watch(announcementsProvider).value ?? const <Announcement>[];
    final matches = ref.watch(matchesProvider).value ?? const <FootballMatch>[];
    final presents = (ref.watch(attendanceProvider).value ?? const [])
        .where((a) => a.memberId == user.id && a.present == true)
        .length;
    final yellowsLeft =
        settings.yellowsPerSuspension -
        counts.yellow % settings.yellowsPerSuspension;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          ProfileHeader(member: user),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StatsRow(
                  stats: [
                    (l.statMatches, user.matchesPlayed),
                    (l.statGoals, user.goals),
                    (l.statCards, counts.yellow + counts.red),
                    (l.statAttendance, presents),
                  ],
                ),
                SectionHeader(
                  title: l.latestAnnouncements,
                  trailing: user.can(AppAction.postAnnouncementToPlayers)
                      ? FilledButton.tonalIcon(
                          key: const Key('newAnnouncement'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              fullscreenDialog: true,
                              builder: (_) => const AnnouncementFormScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(l.newSession),
                        )
                      : null,
                ),
                if (announcements.isEmpty)
                  EmptyNote(l.announcementsEmpty)
                else
                  Card(
                    child: Column(
                      children: [
                        for (final (i, a) in announcements.take(3).indexed) ...[
                          if (i > 0) const Divider(indent: 16, endIndent: 16),
                          AnnouncementTile(announcement: a),
                        ],
                      ],
                    ),
                  ),
                if (user.isPlayer) ...[
                  SectionHeader(title: l.myCards),
                  if (myCards.isNotEmpty && yellowsLeft <= 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _Warning(text: l.suspensionWarning(yellowsLeft)),
                    ),
                  if (myCards.isEmpty)
                    EmptyNote(l.cleanRecord)
                  else
                    CardsLog(
                      cards: myCards,
                      members: [user],
                      matches: matches,
                      showPlayer: false,
                    ),
                ],
                SectionHeader(title: l.settings),
                SettingsSection(member: user),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(authControllerProvider.notifier).signOut(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(l.logout),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.stats});

  final List<(String, int)> stats;

  @override
  Widget build(BuildContext context) {
    return PaddedCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Row(
        children: [
          for (final (label, value) in stats)
            Expanded(
              child: Column(
                children: [
                  Text(
                    '$value',
                    style: context.text.headlineSmall?.copyWith(
                      color: AppColors.blue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: context.text.labelSmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.yellowCard.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.yellowCard),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.text),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: context.text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
