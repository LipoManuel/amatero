import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/permissions/permissions.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/language_toggle.dart';
import '../rules/rules_providers.dart';
import '../auth/set_password_screen.dart';
import 'app_colour_tile.dart';
import 'settings_providers.dart';

class SettingsSection extends ConsumerWidget {
  const SettingsSection({super.key, required this.member});

  final Member member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final accepted = ref.watch(rulesAcceptedProvider);
    final tiles = <Widget>[
      ListTile(
        leading: const Icon(Icons.gavel_rounded),
        title: Text(l.teamRules),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Pill(
              label: accepted ? l.rulesAccepted : l.rulesPending,
              color: accepted ? AppColors.success : AppColors.danger,
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
        onTap: () => context.push(AppRoutes.rules),
      ),
      const AppColourTile(),
      SwitchListTile(
        secondary: const Icon(Icons.notifications_outlined),
        title: Text(l.notifications),
        value: ref.watch(notificationsEnabledProvider),
        onChanged: (v) =>
            ref.read(notificationsEnabledProvider.notifier).set(v),
      ),
      ListTile(
        leading: const Icon(Icons.language_rounded),
        title: Text(l.language),
        trailing: const LanguageToggle(),
      ),
      ListTile(
        leading: const Icon(Icons.lock_reset_rounded),
        title: Text(l.changePassword),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SetPasswordScreen()),
        ),
      ),
      if (canOpenManagement(member.permissionLevel))
        ListTile(
          key: const Key('manageEntry'),
          leading: const Icon(Icons.admin_panel_settings_outlined),
          title: Text(l.manage),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.push(AppRoutes.manage),
        ),
    ];

    return Card(
      child: Column(
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const Divider(indent: 56),
            tiles[i],
          ],
        ],
      ),
    );
  }
}
