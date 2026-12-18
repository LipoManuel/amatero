import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../auth/auth_controller.dart';

/// Blue header with avatar, name, number/position and role chips.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.member});

  final Member member;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final number = member.shirtNumber;
    final position = member.position;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.blueDark, AppColors.blue],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 24),
          child: Column(
            children: [
              Row(
                children: [
                  if (member.isPlayer)
                    TextButton.icon(
                      key: const Key('myPlayerCard'),
                      onPressed: () =>
                          context.push(AppRoutes.player(member.id)),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.white,
                      ),
                      icon: const Icon(Icons.badge_outlined),
                      label: Text(l.myPlayerCard),
                    ),
                  const Spacer(),
                  kDebugMode
                      ? const _DebugRoleMenu()
                      : const SizedBox(height: 48),
                ],
              ),
              CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.white,
                child: Text(
                  number != null ? '$number' : member.initials,
                  style: context.text.headlineMedium?.copyWith(
                    color: AppColors.blue,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                member.fullName,
                style: context.text.titleLarge?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (number != null && position != null)
                Text(
                  l.shirtAndPosition(number, position.label(l)),
                  style: context.text.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  _HeaderChip(label: member.title),
                  _HeaderChip(
                    label: member.permissionLevel.label(l),
                    outlined: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({required this.label, this.outlined = false});

  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: outlined ? Colors.transparent : AppColors.white,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.white),
      ),
      child: Text(
        label,
        style: context.text.labelMedium?.copyWith(
          color: outlined ? AppColors.white : AppColors.blueDark,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Debug builds only: switch the mock user's permission level.
class _DebugRoleMenu extends ConsumerWidget {
  const _DebugRoleMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final current = ref.watch(authControllerProvider)?.permissionLevel;
    return PopupMenuButton<PermissionLevel>(
      tooltip: l.debugSwitchRole,
      icon: const Icon(Icons.bug_report_outlined, color: AppColors.white),
      onSelected: (level) =>
          ref.read(authControllerProvider.notifier).debugSetLevel(level),
      itemBuilder: (_) => [
        PopupMenuItem<PermissionLevel>(
          enabled: false,
          child: Text(l.debugSwitchRole),
        ),
        for (final level in PermissionLevel.values)
          CheckedPopupMenuItem(
            value: level,
            checked: level == current,
            child: Text(level.label(l)),
          ),
      ],
    );
  }
}
