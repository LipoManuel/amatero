import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import '../manage/manage_ui.dart';
import 'equipment_items_screen.dart';
import 'equipment_providers.dart';

/// Admin: record that one or more players received an item, or edit one
/// hand-out ([issue]).
class EquipmentIssueForm extends ConsumerStatefulWidget {
  const EquipmentIssueForm({super.key, this.issue, this.itemId, this.memberId});

  final EquipmentIssue? issue;

  /// Preselected item (from "Ανά είδος").
  final String? itemId;

  /// Preselected player (from a player's page).
  final String? memberId;

  @override
  ConsumerState<EquipmentIssueForm> createState() => _EquipmentIssueFormState();
}

class _EquipmentIssueFormState extends ConsumerState<EquipmentIssueForm> {
  final _formKey = GlobalKey<FormState>();
  late final _size = TextEditingController(text: widget.issue?.size);
  late final _quantity = TextEditingController(
    text: '${widget.issue?.quantity ?? 1}',
  );
  late final _note = TextEditingController(text: widget.issue?.note);
  late String? _itemId = widget.issue?.itemId ?? widget.itemId;
  late final Set<String> _memberIds = {
    if (widget.issue != null) widget.issue!.memberId,
    if (widget.memberId != null) widget.memberId!,
  };
  late DateTime _givenOn = widget.issue?.givenOn ?? DateTime.now();
  bool _saving = false;

  bool get _editing => widget.issue != null;

  @override
  void dispose() {
    _size.dispose();
    _quantity.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final items = ref.watch(equipmentItemsProvider);
    final members = ref.watch(membersProvider);
    final issues = ref.watch(equipmentIssuesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? l.equipmentEditIssue : l.equipmentGiveTitle),
      ),
      body: AsyncValueView(
        value: items,
        builder: (items) {
          // Archived items can't be handed out again, but an existing
          // hand-out keeps showing its own.
          final choices = items
              .where((i) => !i.archived || i.id == _itemId)
              .toList();
          if (choices.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                EmptyNote(l.equipmentNoItems),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => editEquipmentItem(context, ref),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l.equipmentItemNew),
                ),
              ],
            );
          }
          if (_itemId != null && !choices.any((i) => i.id == _itemId)) {
            _itemId = null;
          }
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                DropdownButtonFormField<String>(
                  key: const Key('equipmentItem'),
                  initialValue: _itemId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.equipmentFieldItem),
                  items: [
                    for (final i in choices)
                      DropdownMenuItem(value: i.id, child: Text(i.name)),
                  ],
                  onChanged: (v) => setState(() => _itemId = v),
                  validator: (v) => v == null ? l.loginRequiredField : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('equipmentSize'),
                        controller: _size,
                        decoration: InputDecoration(
                          labelText: l.equipmentFieldSize,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 110,
                      child: TextFormField(
                        key: const Key('equipmentQuantity'),
                        controller: _quantity,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l.equipmentFieldQuantity,
                        ),
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          return n == null || n < 1 ? l.invalidNumber : null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PickerField(
                  label: l.equipmentFieldGivenOn,
                  value: context.formatNumericDate(_givenOn),
                  onTap: () async {
                    final picked = await pickDate(context, _givenOn);
                    if (picked != null) setState(() => _givenOn = picked);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _note,
                  decoration: InputDecoration(labelText: l.equipmentFieldNote),
                  maxLines: 2,
                ),
                SectionHeader(
                  title: l.equipmentFieldPlayers,
                  trailing: _editing
                      ? null
                      : Wrap(
                          spacing: 4,
                          children: [
                            TextButton(
                              key: const Key('equipmentSelectAll'),
                              onPressed: () => setState(
                                () => _memberIds.addAll(
                                  _players(
                                    members.value,
                                    issues.value,
                                  ).map((m) => m.id),
                                ),
                              ),
                              child: Text(l.equipmentSelectAll),
                            ),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _memberIds.clear()),
                              child: Text(l.equipmentSelectNone),
                            ),
                          ],
                        ),
                ),
                AsyncValueView(
                  value: members,
                  builder: (_) => Card(
                    child: Column(
                      children: [
                        for (final m in _players(members.value, issues.value))
                          if (!_editing || _memberIds.contains(m.id))
                            CheckboxListTile(
                              key: Key('equipmentPlayer-${m.id}'),
                              value: _memberIds.contains(m.id),
                              onChanged: _editing
                                  ? null
                                  : (on) => setState(
                                      () => on == true
                                          ? _memberIds.add(m.id)
                                          : _memberIds.remove(m.id),
                                    ),
                              secondary: m.shirtNumber == null
                                  ? InitialsAvatar(
                                      initials: m.initials,
                                      size: 32,
                                    )
                                  : NumberAvatar(
                                      number: m.shirtNumber!,
                                      size: 32,
                                    ),
                              title: Text(m.fullName),
                            ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  key: const Key('equipmentSave'),
                  onPressed: _saving ? null : _save,
                  child: Text(l.save),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Member> _players(List<Member>? members, List<EquipmentIssue>? issues) {
    final list = equipmentMembers(members ?? const [], issues ?? const []);
    // A preselected member who isn't a player (e.g. staff) still shows.
    for (final m in members ?? const <Member>[]) {
      if (_memberIds.contains(m.id) && !list.contains(m)) list.add(m);
    }
    return list;
  }

  Future<void> _save() async {
    final l = context.l10n;
    if (!_formKey.currentState!.validate()) return;
    if (_memberIds.isEmpty) {
      context.showSnack(l.equipmentPickAtLeastOne);
      return;
    }
    String? text(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    EquipmentIssueInput input(String memberId) => EquipmentIssueInput(
      itemId: _itemId!,
      memberId: memberId,
      givenOn: _givenOn,
      quantity: int.parse(_quantity.text.trim()),
      size: text(_size),
      note: text(_note),
      returnedOn: widget.issue?.returnedOn,
    );
    final actions = ref.read(equipmentActionsProvider);
    setState(() => _saving = true);
    final count = _memberIds.length;
    final ok = await runGuarded(
      context,
      () => _editing
          ? actions.updateIssue(widget.issue!.id, input(widget.issue!.memberId))
          : actions.addIssues([for (final id in _memberIds) input(id)]),
      success: _editing ? l.saved : l.equipmentGivenToCount(count),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop();
  }
}
