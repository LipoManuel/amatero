import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/permissions/permissions.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import '../auth/auth_controller.dart';
import '../manage/manage_ui.dart';
import 'equipment_issue_form.dart';
import 'equipment_providers.dart';
import 'equipment_widgets.dart';

/// "Εξοπλισμός": what the club has handed out.
///
/// A player sees their own kit. Coach and admin see every player's, by
/// player or by item; only the admin records and edits hand-outs.
class EquipmentScreen extends ConsumerWidget {
  const EquipmentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;

    if (!user.can(AppAction.viewAllEquipment)) {
      return Scaffold(
        appBar: AppBar(title: Text(l.navEquipment)),
        body: ref
            .watch(equipmentIssuesProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => EquipmentError(e),
              data: (issues) => MemberEquipmentList(
                issues: issuesOf(user.id, issues),
                emptyMessage: l.equipmentMineEmpty,
              ),
            ),
      );
    }

    final canEdit = user.can(AppAction.manageEquipment);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.navEquipment),
          actions: [
            if (canEdit)
              IconButton(
                key: const Key('equipmentItemsButton'),
                tooltip: l.equipmentItems,
                icon: const Icon(Icons.category_outlined),
                onPressed: () => context.push(AppRoutes.manageEquipment),
              ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(key: const Key('tabByPlayer'), text: l.equipmentByPlayer),
              Tab(key: const Key('tabByItem'), text: l.equipmentByItem),
            ],
          ),
        ),
        floatingActionButton: canEdit
            ? FloatingActionButton.extended(
                key: const Key('equipmentGive'),
                onPressed: () =>
                    pushForm<void>(context, const EquipmentIssueForm()),
                icon: const Icon(Icons.add_rounded),
                label: Text(l.equipmentGive),
              )
            : null,
        body: ref
            .watch(equipmentIssuesProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => EquipmentError(e),
              data: (issues) => TabBarView(
                children: [
                  _ByPlayer(issues: issues),
                  _ByItem(issues: issues, canEdit: canEdit),
                ],
              ),
            ),
      ),
    );
  }
}

class _ByPlayer extends ConsumerStatefulWidget {
  const _ByPlayer({required this.issues});

  final List<EquipmentIssue> issues;

  @override
  ConsumerState<_ByPlayer> createState() => _ByPlayerState();
}

class _ByPlayerState extends ConsumerState<_ByPlayer> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AsyncValueView(
      value: ref.watch(membersProvider),
      builder: (members) {
        final query = normalizeForSearch(_query.trim());
        final list = equipmentMembers(members, widget.issues)
            .where(
              (m) =>
                  query.isEmpty ||
                  normalizeForSearch(m.fullName).contains(query),
            )
            .toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            TextField(
              key: const Key('equipmentSearch'),
              decoration: InputDecoration(
                hintText: l.equipmentSearch,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < list.length; i++) ...[
                    if (i > 0) const Divider(indent: 72),
                    _PlayerKitTile(
                      member: list[i],
                      issues: issuesOf(list[i].id, widget.issues),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PlayerKitTile extends StatelessWidget {
  const _PlayerKitTile({required this.member, required this.issues});

  final Member member;
  final List<EquipmentIssue> issues;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final held = issues.where((e) => !e.isReturned).toList();
    final summary = heldSummary(held);
    return ListTile(
      key: Key('equipmentPlayer-${member.id}'),
      onTap: () => context.push(AppRoutes.playerEquipment(member.id)),
      leading: member.shirtNumber == null
          ? InitialsAvatar(initials: member.initials)
          : NumberAvatar(number: member.shirtNumber!),
      title: Text(
        member.fullName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        summary.isEmpty ? l.equipmentNone : summary,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Pill(
        label: l.equipmentCount(held.length),
        color: held.isEmpty ? AppColors.muted : AppColors.blue,
      ),
    );
  }
}

class _ByItem extends ConsumerWidget {
  const _ByItem({required this.issues, required this.canEdit});

  final List<EquipmentIssue> issues;
  final bool canEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final members = {
      for (final m in ref.watch(membersProvider).value ?? const <Member>[])
        m.id: m,
    };
    return AsyncValueView(
      value: ref.watch(equipmentItemsProvider),
      builder: (items) {
        final held = issues.where((e) => !e.isReturned).toList();
        // Archived items only while someone still has them.
        final shown = items
            .where((i) => !i.archived || held.any((e) => e.itemId == i.id))
            .toList();
        if (shown.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              EmptyNote(canEdit ? l.equipmentNoItems : l.equipmentNoItemsCoach),
            ],
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            for (final item in shown)
              _ItemCard(
                item: item,
                issues: held.where((e) => e.itemId == item.id).toList(),
                members: members,
                canEdit: canEdit,
              ),
          ],
        );
      },
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.issues,
    required this.members,
    required this.canEdit,
  });

  final EquipmentItem item;
  final List<EquipmentIssue> issues;
  final Map<String, Member> members;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final holders = {for (final e in issues) e.memberId}.length;
    final sorted = [...issues]
      ..sort(
        (a, b) => (members[a.memberId]?.fullName ?? '').compareTo(
          members[b.memberId]?.fullName ?? '',
        ),
      );
    return Card(
      child: ExpansionTile(
        key: Key('equipmentItemCard-${item.id}'),
        shape: const Border(),
        leading: CircleAvatar(
          backgroundColor: AppColors.blue.withValues(alpha: 0.1),
          child: const Icon(Icons.checkroom_rounded, color: AppColors.blue),
        ),
        title: Text(
          item.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          item.archived
              ? '${l.equipmentHolders(holders)} · ${l.equipmentArchivedBadge}'
              : l.equipmentHolders(holders),
        ),
        children: [
          for (final e in sorted)
            EquipmentIssueTile(
              issue: e,
              canEdit: canEdit,
              title: members[e.memberId]?.fullName ?? '—',
            ),
          if (canEdit && !item.archived)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: Key('equipmentGiveItem-${item.id}'),
                  onPressed: () => pushForm<void>(
                    context,
                    EquipmentIssueForm(itemId: item.id),
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l.equipmentGive),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One player's kit (coach and admin). The admin hands out and edits here.
class PlayerEquipmentScreen extends ConsumerWidget {
  const PlayerEquipmentScreen({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(authControllerProvider);
    final canEdit = user?.can(AppAction.manageEquipment) ?? false;
    Member? member;
    for (final m in ref.watch(membersProvider).value ?? const <Member>[]) {
      if (m.id == memberId) member = m;
    }

    return Scaffold(
      appBar: AppBar(title: Text(member?.fullName ?? l.navEquipment)),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              key: const Key('equipmentGivePlayer'),
              onPressed: () => pushForm<void>(
                context,
                EquipmentIssueForm(memberId: memberId),
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(l.equipmentGive),
            )
          : null,
      body: ref
          .watch(equipmentIssuesProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => EquipmentError(e),
            data: (issues) => MemberEquipmentList(
              issues: issuesOf(memberId, issues),
              emptyMessage: l.equipmentNone,
              canEdit: canEdit,
            ),
          ),
    );
  }
}
