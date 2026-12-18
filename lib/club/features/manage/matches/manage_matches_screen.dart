import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/labels.dart';
import '../../../shared/widgets/common.dart';
import '../../auth/auth_controller.dart';
import '../manage_ui.dart';
import 'match_admin_screen.dart';
import 'match_form_screen.dart';
import '../../../core/club_context.dart';

/// All fixtures. Admins add/edit/delete them; coaches open a match to run
/// match day (squad, score, goals, cards).
class ManageMatchesScreen extends ConsumerWidget {
  const ManageMatchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final canEditFixtures =
        !kOfficialFixtures && user.can(AppAction.editCompetitions);

    return ManageListScaffold(
      title: l.navMatches,
      addLabel: l.matchNew,
      onAdd: canEditFixtures
          ? () => pushForm<void>(context, const MatchFormScreen())
          : null,
      body: AsyncValueView(
        value: ref.watch(matchesProvider),
        builder: (matches) {
          final upcoming = matches.where((m) => !m.isPlayed).toList()
            ..sort((a, b) => a.kickoff.compareTo(b.kickoff));
          final played = matches.where((m) => m.isPlayed).toList()
            ..sort((a, b) => b.kickoff.compareTo(a.kickoff));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            children: [
              SectionHeader(title: l.nextMatch),
              if (upcoming.isEmpty) EmptyNote(l.noUpcomingMatch),
              for (final m in upcoming) _MatchRow(match: m),
              SectionHeader(title: l.results),
              if (played.isEmpty) EmptyNote(l.noResults),
              for (final m in played) _MatchRow(match: m),
            ],
          );
        },
      ),
    );
  }
}

class _MatchRow extends StatelessWidget {
  const _MatchRow({required this.match});

  final FootballMatch match;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => MatchAdminScreen(matchId: match.id),
            ),
          ),
          title: Text(
            '${match.isHome ? ourClubName() : match.opponent} – '
            '${match.isHome ? match.opponent : ourClubName()}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '${match.competition.label(l)} · ${match.roundLabel} · '
            '${context.formatShortDate(match.kickoff)} ${context.formatTime(match.kickoff)}',
          ),
          trailing: match.isPlayed
              ? Text(
                  match.scoreLabel!,
                  style: context.text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                )
              : Pill(
                  label: match.squadPublished
                      ? l.squadPublishedBadge
                      : l.squadDraftBadge,
                  color: match.squadPublished
                      ? AppColors.success
                      : AppColors.muted,
                ),
        ),
      ),
    );
  }
}
