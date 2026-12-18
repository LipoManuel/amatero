import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/widgets/common.dart';
import '../../../shared/widgets/crest.dart';
import '../../../shared/widgets/team_crest.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';

/// Admin: the clubs we play against.
class OpponentsScreen extends ConsumerWidget {
  const OpponentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final actions = ref.read(manageActionsProvider);

    return ManageListScaffold(
      title: l.tileOpponents,
      addLabel: l.opponentNew,
      onAdd: () => _editTeam(context, ref),
      body: AsyncValueView(
        value: ref.watch(teamsProvider),
        builder: (teams) {
          final sorted = [...teams]
            ..sort((a, b) {
              if (a.isUs != b.isUs) return a.isUs ? -1 : 1;
              return a.name.compareTo(b.name);
            });
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < sorted.length; i++) ...[
                      if (i > 0) const Divider(indent: 72),
                      ListTile(
                        leading: TeamCrest(
                          team: sorted[i],
                          name: sorted[i].name,
                          size: 36,
                        ),
                        title: Text(sorted[i].name),
                        subtitle: sorted[i].isUs
                            ? Text(l.ourTeamBadge)
                            : (sorted[i].shortName == null
                                  ? null
                                  : Text(sorted[i].shortName!)),
                        onTap: sorted[i].isUs
                            ? null
                            : () => _editTeam(context, ref, sorted[i]),
                        trailing: sorted[i].isUs
                            ? null
                            : IconButton(
                                tooltip: l.delete,
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.danger,
                                ),
                                onPressed: () async {
                                  final ok = await confirmDelete(
                                    context,
                                    name: sorted[i].name,
                                  );
                                  if (ok && context.mounted) {
                                    await runGuarded(
                                      context,
                                      () => actions.deleteTeam(sorted[i].id),
                                      success: l.deleted,
                                    );
                                  }
                                },
                              ),
                      ),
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

  Future<void> _editTeam(BuildContext context, WidgetRef ref, [Team? team]) =>
      showDialog<void>(
        context: context,
        builder: (_) => _TeamDialog(team: team),
      );
}

/// Add or edit an opponent: name, short name and crest image.
class _TeamDialog extends ConsumerStatefulWidget {
  const _TeamDialog({this.team});

  final Team? team;

  @override
  ConsumerState<_TeamDialog> createState() => _TeamDialogState();
}

class _TeamDialogState extends ConsumerState<_TeamDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.team?.name);
  late final _short = TextEditingController(text: widget.team?.shortName);

  /// The saved crest; null once removed.
  late String? _crestUrl = widget.team?.crestUrl;

  /// A new image picked in this dialog, uploaded on save.
  Uint8List? _newBytes;
  String? _newName;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _short.dispose();
    super.dispose();
  }

  bool get _hasCrest => _newBytes != null || _crestUrl != null;

  Future<void> _pick() async {
    // Resized on the device (also on the web) to keep uploads small; no
    // imageQuality, so PNGs keep their transparent background.
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _newBytes = bytes;
      _newName = file.name;
    });
  }

  void _remove() => setState(() {
    _newBytes = null;
    _newName = null;
    _crestUrl = null;
  });

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l = context.l10n;
    final actions = ref.read(manageActionsProvider);
    setState(() => _busy = true);
    final ok = await runGuarded(context, () async {
      var crestUrl = _crestUrl;
      if (_newBytes != null) {
        crestUrl = await actions.uploadTeamCrest(_newBytes!, _newName!);
      }
      final short = _short.text.trim();
      await actions.saveTeam(
        Team(
          id: widget.team?.id ?? '',
          name: _name.text.trim(),
          shortName: short.isEmpty ? null : short,
          crestUrl: crestUrl,
        ),
      );
    }, success: l.saved);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    const size = 72.0;
    final name = _name.text.trim();
    final Widget preview = _newBytes != null
        ? Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border, width: 3),
            ),
            padding: const EdgeInsets.all(size * 0.1),
            child: ClipOval(
              child: Image.memory(_newBytes!, fit: BoxFit.contain),
            ),
          )
        : _crestUrl != null
        ? TeamCrestImage(url: _crestUrl!, name: name, size: size)
        : OpponentCrest(name: name, size: size);

    return AlertDialog(
      title: Text(widget.team == null ? l.opponentNew : l.opponentEdit),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  KeyedSubtree(
                    key: const Key('teamCrestPreview'),
                    child: preview,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.teamCrest,
                          style: context.text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Wrap(
                          spacing: 4,
                          children: [
                            TextButton.icon(
                              key: const Key('pickTeamCrest'),
                              onPressed: _busy ? null : _pick,
                              icon: const Icon(Icons.image_outlined),
                              label: Text(
                                _hasCrest ? l.teamCrestChange : l.pickImage,
                              ),
                            ),
                            if (_hasCrest)
                              TextButton(
                                key: const Key('removeTeamCrest'),
                                onPressed: _busy ? null : _remove,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                ),
                                child: Text(l.teamCrestRemove),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 12),
                child: Text(
                  l.teamCrestHint,
                  style: context.text.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ),
              TextFormField(
                controller: _name,
                autofocus: widget.team == null,
                decoration: InputDecoration(labelText: l.fieldTeamName),
                onChanged: (_) => setState(() {}),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? l.loginRequiredField : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _short,
                decoration: InputDecoration(labelText: l.fieldShortName),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l.save),
        ),
      ],
    );
  }
}
