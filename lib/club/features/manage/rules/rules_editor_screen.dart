import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/widgets/common.dart';
import '../../rules/rules_providers.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';

/// Admin: edit, add, reorder and delete rule sections, and publish a new
/// version (everyone must accept again).
class RulesEditorScreen extends ConsumerWidget {
  const RulesEditorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final version = ref.watch(rulesVersionProvider).value;
    final actions = ref.read(manageActionsProvider);

    return ManageListScaffold(
      title: l.teamRules,
      addLabel: l.sectionNew,
      onAdd: () => pushForm<void>(context, const _SectionForm()),
      actions: [
        IconButton(
          tooltip: l.publishVersion,
          icon: const Icon(Icons.publish_rounded),
          onPressed: () => _publish(context, ref, version),
        ),
      ],
      body: AsyncValueView(
        value: ref.watch(ruleSectionsProvider),
        builder: (sections) {
          Future<void> move(int from, int to) {
            final ids = sections.map((s) => s.id).toList();
            final id = ids.removeAt(from);
            ids.insert(to, id);
            return runGuarded(context, () => actions.reorderSections(ids));
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (version != null)
                Text(
                  l.rulesVersion(
                    version.version,
                    context.formatNumericDate(version.updatedAt),
                  ),
                  style: context.text.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              const SizedBox(height: 6),
              Text(l.rulesEditHint, style: context.text.bodySmall),
              const SizedBox(height: 12),
              if (sections.isEmpty) EmptyNote(l.noRules),
              for (var i = 0; i < sections.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      onTap: () => pushForm<void>(
                        context,
                        _SectionForm(section: sections[i]),
                      ),
                      title: Text(
                        '${i + 1}. ${sections[i].title}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        sections[i].body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l.moveUp,
                            icon: const Icon(Icons.arrow_upward_rounded),
                            onPressed: i == 0 ? null : () => move(i, i - 1),
                          ),
                          IconButton(
                            tooltip: l.moveDown,
                            icon: const Icon(Icons.arrow_downward_rounded),
                            onPressed: i == sections.length - 1
                                ? null
                                : () => move(i, i + 1),
                          ),
                          IconButton(
                            tooltip: l.delete,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.danger,
                            ),
                            onPressed: () async {
                              final ok = await confirmDelete(
                                context,
                                name: sections[i].title,
                              );
                              if (ok && context.mounted) {
                                await runGuarded(
                                  context,
                                  () => actions.deleteSection(sections[i].id),
                                  success: l.deleted,
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _publish(
    BuildContext context,
    WidgetRef ref,
    RulesVersion? current,
  ) async {
    final l = context.l10n;
    final label = TextEditingController(text: _nextVersion(current?.version));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.publishVersion),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.publishVersionBody),
            const SizedBox(height: 12),
            TextField(
              controller: label,
              decoration: InputDecoration(labelText: l.fieldVersion),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.publishVersion),
          ),
        ],
      ),
    );
    final version = label.text.trim();
    label.dispose();
    if (ok != true || version.isEmpty || !context.mounted) return;
    await runGuarded(
      context,
      () => ref.read(manageActionsProvider).publishRulesVersion(version),
      success: l.versionPublished(version),
    );
  }

  /// "1.0" -> "2.0"; anything else -> "".
  String _nextVersion(String? current) {
    final major = int.tryParse((current ?? '').split('.').first);
    return major == null ? '' : '${major + 1}.0';
  }
}

class _SectionForm extends ConsumerStatefulWidget {
  const _SectionForm({this.section});

  final RuleSection? section;

  @override
  ConsumerState<_SectionForm> createState() => _SectionFormState();
}

class _SectionFormState extends ConsumerState<_SectionForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.section?.title);
  late final _body = TextEditingController(text: widget.section?.body);

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String? required(String? v) =>
        (v ?? '').trim().isEmpty ? l.loginRequiredField : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.section == null ? l.sectionNew : l.sectionEdit),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _title,
              decoration: InputDecoration(labelText: l.fieldSectionTitle),
              validator: required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _body,
              minLines: 6,
              maxLines: 16,
              decoration: InputDecoration(
                labelText: l.fieldSectionBody,
                alignLabelWithHint: true,
              ),
              validator: required,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                final navigator = Navigator.of(context);
                final s = widget.section;
                final ok = await runGuarded(
                  context,
                  () => ref
                      .read(manageActionsProvider)
                      .saveSection(
                        RuleSection(
                          id: s?.id ?? '',
                          order: s?.order ?? 0,
                          title: _title.text.trim(),
                          body: _body.text.trim(),
                        ),
                      ),
                  success: l.saved,
                );
                if (ok) navigator.pop();
              },
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
  }
}
