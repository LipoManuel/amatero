import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/labels.dart';
import '../../../shared/widgets/common.dart';
import '../../auth/auth_controller.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';
import 'member_form_screen.dart';

/// Members list. Admins see everyone; coaches see and manage players.
class MembersScreen extends ConsumerStatefulWidget {
  const MembersScreen({super.key});

  @override
  ConsumerState<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends ConsumerState<MembersScreen> {
  var _query = '';
  var _showInactive = false;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final isAdmin = user.seesAsAdmin;

    return ManageListScaffold(
      title: isAdmin ? l.manageMembers : l.tileMembersCoach,
      addLabel: isAdmin ? l.membersNew : l.playersNew,
      onAdd: () => pushForm<void>(context, const MemberFormScreen()),
      body: AsyncValueView(
        value: ref.watch(allMembersProvider),
        builder: (members) {
          final visible =
              members
                  .where(
                    (m) =>
                        (isAdmin ||
                            m.permissionLevel == PermissionLevel.player) &&
                        (_showInactive || m.active) &&
                        (_query.isEmpty ||
                            normalizeForSearch(
                              m.fullName,
                            ).contains(normalizeForSearch(_query))),
                  )
                  .toList()
                ..sort((a, b) => a.fullName.compareTo(b.fullName));

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            children: [
              if (!isAdmin)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    l.coachCreatesPlayersOnly,
                    style: context.text.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ),
              TextField(
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: InputDecoration(
                  hintText: l.teamSearchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.showInactive),
                value: _showInactive,
                onChanged: (v) => setState(() => _showInactive = v),
              ),
              if (visible.isEmpty)
                EmptyNote(l.noMembersFound)
              else
                Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < visible.length; i++) ...[
                        if (i > 0) const Divider(indent: 72),
                        _MemberRow(member: visible[i]),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final number = member.shirtNumber;
    return ListTile(
      onTap: () => pushForm<void>(context, MemberFormScreen(member: member)),
      leading: number != null
          ? NumberAvatar(number: number)
          : InitialsAvatar(initials: member.initials),
      title: Text(
        member.fullName.isEmpty ? (member.email ?? '—') : member.fullName,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: member.active ? null : AppColors.muted,
        ),
      ),
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Pill(
            label: member.permissionLevel.label(l),
            color: member.permissionLevel.color,
          ),
          if (member.position != null) Text(member.position!.label(l)),
          if (!member.active) Pill(label: l.inactive, color: AppColors.danger),
          if (member.mustChangePassword)
            Pill(label: l.mustChangePasswordBadge, color: AppColors.muted),
        ],
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
