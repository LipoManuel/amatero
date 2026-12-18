import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/member.dart';
import '../../shared/context_ext.dart';
import '../auth/auth_controller.dart';
import 'exercises_tab.dart';
import 'next_tab.dart';
import 'players_tab.dart';
import 'schedule_tab.dart';

/// Προπονήσεις, with tabs per role:
///  - coach/admin: Πρόγραμμα · Επόμενη · Ασκήσεις · Παίκτες (editing)
///  - player/captain: Επόμενη · Πρόγραμμα · Ασκήσεις · Στατιστικά
///  - staff: Επόμενη · Πρόγραμμα · Ασκήσεις
class TrainingScreen extends ConsumerWidget {
  const TrainingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final coach = user.can(AppAction.manageTrainings);
    final staff = user.permissionLevel == PermissionLevel.staff;

    final tabs = <(Key, String, Widget)>[
      if (coach) ...[
        (const Key('tabSchedule'), l.tabSchedule, const ScheduleTab()),
        (const Key('tabNext'), l.tabNext, const NextTab()),
      ] else ...[
        (const Key('tabNext'), l.tabNext, const NextTab()),
        (const Key('tabSchedule'), l.tabSchedule, const ScheduleTab()),
      ],
      (const Key('tabExercises'), l.tabExercises, const ExercisesTab()),
      if (coach)
        (const Key('tabPlayers'), l.tabPlayers, const PlayersTab())
      else if (!staff)
        (const Key('tabPlayers'), l.tabMyStats, const PlayersTab()),
    ];

    return DefaultTabController(
      // A new controller when the number of tabs changes (role switch).
      key: ValueKey(tabs.length),
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.navTraining),
          bottom: TabBar(
            // Fixed tabs, all visible on a phone.
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            labelStyle: context.text.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            labelColor: AppColors.blue,
            indicatorColor: AppColors.blue,
            unselectedLabelColor: AppColors.muted,
            tabs: [
              for (final (key, text, _) in tabs) Tab(key: key, text: text),
            ],
          ),
        ),
        body: TabBarView(children: [for (final (_, _, page) in tabs) page]),
      ),
    );
  }
}
