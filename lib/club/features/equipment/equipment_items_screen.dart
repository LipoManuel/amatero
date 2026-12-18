import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import '../manage/manage_ui.dart';
import 'equipment_providers.dart';
import 'equipment_widgets.dart';

/// Admin: the kinds of kit the club hands out (jacket, bag, socks…).
class EquipmentItemsScreen extends ConsumerWidget {
  const EquipmentItemsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final items = ref.watch(equipmentItemsProvider);
    final issues = ref.watch(equipmentIssuesProvider).value ?? const [];

    return ManageListScaffold(
      title: l.equipmentItems,
      addLabel: l.equipmentItemNew,
      onAdd: () => editEquipmentItem(context, ref),
      body: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EquipmentError(e),
        data: (items) {
          final active = items.where((i) => !i.archived).toList();
          final archived = items.where((i) => i.archived).toList();
          int holders(String itemId) => {
            for (final e in issues)
              if (e.itemId == itemId && !e.isReturned) e.memberId,
          }.length;

          Widget tile(EquipmentItem item) => ListTile(
            key: Key('equipmentItem-${item.id}'),
            leading: CircleAvatar(
              backgroundColor: AppColors.blue.withValues(alpha: 0.1),
              child: Icon(
                Icons.checkroom_rounded,
                color: item.archived ? AppColors.muted : AppColors.blue,
              ),
            ),
            title: Text(
              item.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              [
                if (item.description != null && item.description!.isNotEmpty)
                  item.description!,
                l.equipmentHolders(holders(item.id)),
              ].join(' · '),
            ),
            onTap: () => editEquipmentItem(context, ref, item),
            trailing: item.archived
                ? TextButton(
                    onPressed: () => runGuarded(
                      context,
                      () => ref
                          .read(equipmentActionsProvider)
                          .setItemArchived(item.id, archived: false),
                      success: l.saved,
                    ),
                    child: Text(l.equipmentRestore),
                  )
                : IconButton(
                    tooltip: l.delete,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.danger,
                    ),
                    onPressed: () => _delete(context, ref, item),
                  ),
          );

          Widget card(List<EquipmentItem> list) => Card(
            child: Column(
              children: [
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0) const Divider(indent: 72),
                  tile(list[i]),
                ],
              ],
            ),
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (active.isEmpty) ...[
                const SizedBox(height: 8),
                EmptyNote(l.equipmentNoItems),
              ] else
                card(active),
              if (archived.isNotEmpty) ...[
                SectionHeader(title: l.equipmentArchivedSection),
                card(archived),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    EquipmentItem item,
  ) async {
    final l = context.l10n;
    final ok = await confirmDelete(context, name: item.name);
    if (!ok || !context.mounted) return;
    var archived = false;
    final done = await runGuarded(
      context,
      () async => archived = await ref
          .read(equipmentActionsProvider)
          .deleteOrArchiveItem(item.id),
    );
    if (done && context.mounted) {
      context.showSnack(archived ? l.equipmentItemArchived : l.deleted);
    }
  }
}

/// Dialog to create ([item] null) or rename a kind of kit.
Future<void> editEquipmentItem(
  BuildContext context,
  WidgetRef ref, [
  EquipmentItem? item,
]) async {
  final l = context.l10n;
  final result = await showDialog<({String name, String? description})>(
    context: context,
    builder: (_) => _ItemDialog(item: item),
  );
  if (result == null || !context.mounted) return;
  await runGuarded(
    context,
    () => ref
        .read(equipmentActionsProvider)
        .saveItem(
          EquipmentItem(
            id: item?.id ?? '',
            name: result.name,
            description: result.description,
            archived: item?.archived ?? false,
          ),
        ),
    success: l.saved,
  );
}

class _ItemDialog extends StatefulWidget {
  const _ItemDialog({this.item});

  final EquipmentItem? item;

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?.name);
  late final _description = TextEditingController(
    text: widget.item?.description,
  );

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(
        widget.item == null ? l.equipmentItemNew : l.equipmentItemEdit,
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('equipmentItemName'),
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.equipmentItemName),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? l.loginRequiredField : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l.equipmentItemDescription,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('equipmentItemSave'),
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final description = _description.text.trim();
            Navigator.of(context).pop((
              name: _name.text.trim(),
              description: description.isEmpty ? null : description,
            ));
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}
