import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/labels.dart';
import '../../../shared/widgets/announcement_tile.dart';
import '../../../shared/widgets/common.dart';
import '../../auth/auth_controller.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';

/// Announcements: post new ones; delete your own (admin: any).
class ManageAnnouncementsScreen extends ConsumerWidget {
  const ManageAnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final isAdmin = user.seesAsAdmin;

    return ManageListScaffold(
      title: l.announcements,
      addLabel: l.announcementNew,
      onAdd: () => pushForm<void>(context, const AnnouncementFormScreen()),
      body: AsyncValueView(
        value: ref.watch(announcementsProvider),
        builder: (list) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            if (list.isEmpty) EmptyNote(l.announcementsEmpty),
            for (final a in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: AnnouncementTile(announcement: a)),
                      if (isAdmin || a.authorId == user.id)
                        IconButton(
                          tooltip: l.delete,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.danger,
                          ),
                          onPressed: () async {
                            final ok = await confirmDelete(
                              context,
                              name: a.title,
                            );
                            if (ok && context.mounted) {
                              await runGuarded(
                                context,
                                () => ref
                                    .read(manageActionsProvider)
                                    .deleteAnnouncement(a.id),
                                success: l.deleted,
                              );
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// New announcement. Admins choose the audience; coaches and captains post
/// to players only.
class AnnouncementFormScreen extends ConsumerStatefulWidget {
  const AnnouncementFormScreen({super.key});

  @override
  ConsumerState<AnnouncementFormScreen> createState() =>
      _AnnouncementFormScreenState();
}

class _AnnouncementFormScreenState
    extends ConsumerState<AnnouncementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  var _audience = Audience.players;
  var _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final canPostAll = user.can(AppAction.postAnnouncementToAll);
    String? required(String? v) =>
        (v ?? '').trim().isEmpty ? l.loginRequiredField : null;

    return Scaffold(
      appBar: AppBar(title: Text(l.announcementNew)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              key: const Key('announcementTitle'),
              controller: _title,
              decoration: InputDecoration(labelText: l.fieldAnnTitle),
              validator: required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _body,
              maxLines: 6,
              decoration: InputDecoration(labelText: l.fieldAnnBody),
              validator: required,
            ),
            const SizedBox(height: 12),
            Text(l.fieldAudience, style: context.text.labelLarge),
            const SizedBox(height: 6),
            SegmentedButton<Audience>(
              showSelectedIcon: false,
              segments: [
                for (final a in Audience.values)
                  ButtonSegment(
                    value: a,
                    label: Text(a.label(l)),
                    enabled: canPostAll || a == Audience.players,
                  ),
              ],
              selected: {_audience},
              onSelectionChanged: (s) => setState(() => _audience = s.first),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('announcementSave'),
              onPressed: _busy
                  ? null
                  : () async {
                      if (!_formKey.currentState!.validate()) return;
                      setState(() => _busy = true);
                      final navigator = Navigator.of(context);
                      final ok = await runGuarded(
                        context,
                        () => ref
                            .read(manageActionsProvider)
                            .createAnnouncement(
                              title: _title.text.trim(),
                              body: _body.text.trim(),
                              audience: canPostAll
                                  ? _audience
                                  : Audience.players,
                            ),
                        success: l.saved,
                      );
                      if (!mounted) return;
                      setState(() => _busy = false);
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
