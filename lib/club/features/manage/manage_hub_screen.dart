import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/permissions/permissions.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/context_ext.dart';
import '../auth/auth_controller.dart';
import '../../core/club_context.dart';

/// "Διαχείριση": tiles for the areas the member may manage.
class ManageHubScreen extends ConsumerWidget {
  const ManageHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final isAdmin = user.seesAsAdmin;

    final tiles = <_Tile>[
      if (user.can(AppAction.managePlayers) ||
          user.can(AppAction.manageMembers))
        _Tile(
          key: const Key('tileMembers'),
          icon: Icons.group_outlined,
          label: isAdmin ? l.filterAll : l.tileMembersCoach,
          route: AppRoutes.manageMembers,
        ),
      if (user.can(AppAction.manageTrainings))
        _Tile(
          key: const Key('tileTrainings'),
          icon: Icons.directions_run_rounded,
          label: l.navTraining,
          route: AppRoutes.manageTrainings,
        ),
      if (user.can(AppAction.enterResults) ||
          user.can(AppAction.editCompetitions))
        _Tile(
          key: const Key('tileMatches'),
          icon: Icons.sports_soccer_rounded,
          label: l.navMatches,
          route: AppRoutes.manageMatches,
        ),
      if (!kOfficialFixtures && user.can(AppAction.editCompetitions))
        _Tile(
          key: const Key('tileOpponents'),
          icon: Icons.shield_outlined,
          label: l.tileOpponents,
          route: AppRoutes.manageOpponents,
        ),
      if (!kOfficialFixtures && user.can(AppAction.editCompetitions))
        _Tile(
          key: const Key('tileStandings'),
          icon: Icons.leaderboard_outlined,
          label: l.standings,
          route: AppRoutes.manageStandings,
        ),
      if (!kOfficialFixtures && user.can(AppAction.editCompetitions))
        _Tile(
          key: const Key('tileCup'),
          icon: Icons.emoji_events_outlined,
          label: l.manageCup,
          route: AppRoutes.manageCup,
        ),
      if (user.can(AppAction.postAnnouncementToPlayers))
        _Tile(
          key: const Key('tileAnnouncements'),
          icon: Icons.campaign_outlined,
          label: l.announcements,
          route: AppRoutes.manageAnnouncements,
        ),
      if (user.can(AppAction.editRules))
        _Tile(
          key: const Key('tileRules'),
          icon: Icons.gavel_rounded,
          label: l.teamRules,
          route: AppRoutes.manageRules,
        ),
      if (user.can(AppAction.manageEquipment))
        _Tile(
          key: const Key('tileEquipment'),
          icon: Icons.checkroom_rounded,
          label: l.equipmentItems,
          route: AppRoutes.manageEquipment,
        ),
      if (user.can(AppAction.editSettings))
        _Tile(
          key: const Key('tileSettings'),
          icon: Icons.tune_rounded,
          label: l.settings,
          route: AppRoutes.manageSettings,
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l.manage)),
      body: GridView.extent(
        padding: const EdgeInsets.all(16),
        maxCrossAxisExtent: 200,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.25,
        children: tiles,
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.icon,
    required this.label,
    required this.route,
  });

  final IconData icon;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => context.push(route),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.blue.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.blue, size: 28),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
