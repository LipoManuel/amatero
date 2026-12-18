import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import '../manage/manage_ui.dart';
import 'equipment_issue_form.dart';
import 'equipment_providers.dart';

/// The error of an equipment list: the server's message when there is one
/// (e.g. "run 0011_equipment"), otherwise the generic one.
class EquipmentError extends StatelessWidget {
  const EquipmentError(this.error, {super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    final message = error is AppFailure
        ? error.message
        : context.l10n.genericError;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}

/// One hand-out: item, size, quantity, dates. The admin taps it for actions.
class EquipmentIssueTile extends ConsumerWidget {
  const EquipmentIssueTile({
    super.key,
    required this.issue,
    this.canEdit = false,
    this.title,
  });

  final EquipmentIssue issue;
  final bool canEdit;

  /// Shown instead of the item name (e.g. the player's name).
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final details = [
      if (issue.size != null && issue.size!.isNotEmpty) issue.size!,
      if (issue.quantity > 1) '×${issue.quantity}',
      l.equipmentGivenOn(context.formatNumericDate(issue.givenOn)),
      if (issue.returnedOn != null)
        l.equipmentReturnedOn(context.formatNumericDate(issue.returnedOn!)),
    ].join(' · ');
    return ListTile(
      key: Key('equipmentIssue-${issue.id}'),
      leading: CircleAvatar(
        backgroundColor: (issue.isReturned ? AppColors.muted : AppColors.blue)
            .withValues(alpha: 0.1),
        child: Icon(
          issue.isReturned
              ? Icons.assignment_return_outlined
              : Icons.checkroom_rounded,
          color: issue.isReturned ? AppColors.muted : AppColors.blue,
        ),
      ),
      title: Text(
        title ?? issue.itemName,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: issue.isReturned ? AppColors.muted : null,
        ),
      ),
      subtitle: Text(
        [
          details,
          if (issue.note != null && issue.note!.isNotEmpty) issue.note!,
        ].join('\n'),
      ),
      isThreeLine: issue.note != null && issue.note!.isNotEmpty,
      trailing: canEdit ? const Icon(Icons.more_vert) : null,
      onTap: canEdit ? () => _showActions(context, ref) : null,
    );
  }

  Future<void> _showActions(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final actions = ref.read(equipmentActionsProvider);
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(l.edit),
              onTap: () => Navigator.of(context).pop('edit'),
            ),
            ListTile(
              key: const Key('equipmentToggleReturned'),
              leading: Icon(
                issue.isReturned
                    ? Icons.undo_rounded
                    : Icons.assignment_return_outlined,
              ),
              title: Text(
                issue.isReturned
                    ? l.equipmentUndoReturn
                    : l.equipmentMarkReturned,
              ),
              onTap: () => Navigator.of(context).pop('returned'),
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
              ),
              title: Text(
                l.delete,
                style: const TextStyle(color: AppColors.danger),
              ),
              onTap: () => Navigator.of(context).pop('delete'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || choice == null) return;
    switch (choice) {
      case 'edit':
        await pushForm<void>(context, EquipmentIssueForm(issue: issue));
      case 'returned':
        await runGuarded(
          context,
          () => actions.setReturned(
            issue.id,
            issue.isReturned ? null : DateTime.now(),
          ),
          success: l.saved,
        );
      case 'delete':
        final ok = await confirmDelete(context, name: issue.itemName);
        if (ok && context.mounted) {
          await runGuarded(
            context,
            () => actions.deleteIssue(issue.id),
            success: l.deleted,
          );
        }
    }
  }
}

/// What one member has now and what they gave back.
class MemberEquipmentList extends StatelessWidget {
  const MemberEquipmentList({
    super.key,
    required this.issues,
    required this.emptyMessage,
    this.canEdit = false,
  });

  final List<EquipmentIssue> issues;
  final String emptyMessage;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final held = issues.where((e) => !e.isReturned).toList();
    final returned = issues.where((e) => e.isReturned).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        if (issues.isEmpty) ...[
          const SizedBox(height: 16),
          EmptyNote(emptyMessage),
        ],
        if (held.isNotEmpty) ...[
          SectionHeader(title: l.equipmentHasNow),
          _IssueCard(issues: held, canEdit: canEdit),
        ],
        if (returned.isNotEmpty) ...[
          SectionHeader(title: l.equipmentReturnedSection),
          _IssueCard(issues: returned, canEdit: canEdit),
        ],
      ],
    );
  }
}

class _IssueCard extends StatelessWidget {
  const _IssueCard({required this.issues, required this.canEdit});

  final List<EquipmentIssue> issues;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < issues.length; i++) ...[
            if (i > 0) const Divider(indent: 72),
            EquipmentIssueTile(issue: issues[i], canEdit: canEdit),
          ],
        ],
      ),
    );
  }
}
