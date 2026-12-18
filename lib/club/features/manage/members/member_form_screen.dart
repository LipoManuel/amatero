import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/labels.dart';
import '../../auth/auth_controller.dart';
import '../../auth/password_reset_dialog.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';

/// Create ([member] null) or edit a member. Admins set every field; coaches
/// create and edit players only (no email/title/level changes).
class MemberFormScreen extends ConsumerStatefulWidget {
  const MemberFormScreen({super.key, this.member});

  final Member? member;

  @override
  ConsumerState<MemberFormScreen> createState() => _MemberFormScreenState();
}

class _MemberFormScreenState extends ConsumerState<MemberFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.member?.email);
  late final _name = TextEditingController(text: widget.member?.fullName);
  late final _title = TextEditingController(text: widget.member?.title);
  late final _shirt = TextEditingController(
    text: widget.member?.shirtNumber?.toString(),
  );
  late final _phone = TextEditingController(text: widget.member?.phone);
  late var _level = widget.member?.permissionLevel ?? PermissionLevel.player;
  late Position? _position = widget.member?.position;
  late var _injured = widget.member?.isInjured ?? false;
  var _sendInvite = false;
  var _busy = false;

  bool get _creating => widget.member == null;

  @override
  void dispose() {
    for (final c in [_email, _name, _title, _shirt, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _trimOrNull(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  MemberInput get _input => MemberInput(
    email: _trimOrNull(_email),
    fullName: _name.text.trim(),
    title: _trimOrNull(_title),
    level: _level,
    shirtNumber: parseIntOrNull(_shirt.text),
    position: _position,
    phone: _trimOrNull(_phone),
    isInjured: _injured,
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final actions = ref.read(manageActionsProvider);
    final l = context.l10n;
    final navigator = Navigator.of(context);
    CreatedMember? created;
    final ok = await runGuarded(context, () async {
      if (_creating) {
        created = await actions.createMember(_input, sendInvite: _sendInvite);
      } else {
        await actions.updateMember(widget.member!.id, _input);
      }
    }, success: _creating ? null : l.saved);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;

    final password = created?.temporaryPassword;
    if (password != null) {
      await showTemporaryPassword(
        context,
        name: _name.text.trim(),
        password: password,
      );
    } else if (created != null) {
      context.showSnack(l.inviteSent(_email.text.trim()));
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final isAdmin = user.seesAsAdmin;
    final isSelf = widget.member?.id == user.id;

    String? required(String? v) =>
        (v == null || v.trim().isEmpty) ? l.loginRequiredField : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _creating ? (isAdmin ? l.membersNew : l.playersNew) : l.memberEdit,
        ),
        actions: [
          if (!_creating)
            _MemberMenu(
              member: widget.member!,
              isAdmin: isAdmin,
              isSelf: isSelf,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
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
            TextFormField(
              key: const Key('memberEmail'),
              controller: _email,
              enabled: _creating || isAdmin,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: l.loginEmailLabel),
              validator: (v) {
                if (!_creating && !isAdmin) return null;
                return isValidEmail(v ?? '') ? null : l.loginInvalidEmail;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('memberName'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l.fieldFullName),
              validator: required,
            ),
            const SizedBox(height: 12),
            if (isAdmin) ...[
              TextFormField(
                controller: _title,
                decoration: InputDecoration(labelText: l.fieldTitle),
              ),
              const SizedBox(height: 12),
            ],
            DropdownButtonFormField<PermissionLevel>(
              key: const Key('memberLevel'),
              initialValue: _level,
              decoration: InputDecoration(labelText: l.fieldLevel),
              items: [
                for (final level
                    in isAdmin
                        ? PermissionLevel.values
                        : const [PermissionLevel.player])
                  DropdownMenuItem(value: level, child: Text(level.label(l))),
              ],
              onChanged: isAdmin && !isSelf
                  ? (v) => setState(() => _level = v ?? _level)
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 130,
                  child: TextFormField(
                    key: const Key('memberShirt'),
                    controller: _shirt,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: l.fieldShirtNumber,
                      helperText: l.shirtNumberRange,
                    ),
                    validator: (v) {
                      final n = parseIntOrNull(v ?? '');
                      if ((v ?? '').trim().isEmpty) return null;
                      return n == null || n < 1 || n > 99
                          ? l.shirtNumberRange
                          : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<Position?>(
                    initialValue: _position,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.fieldPosition),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.noPosition)),
                      for (final p in Position.values)
                        DropdownMenuItem(value: p, child: Text(p.label(l))),
                    ],
                    onChanged: (v) => setState(() => _position = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: l.fieldPhone),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.fieldInjured),
              value: _injured,
              onChanged: (v) => setState(() => _injured = v),
            ),
            if (_creating)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.sendInvite),
                subtitle: Text(l.sendInviteHint),
                value: _sendInvite,
                onChanged: (v) => setState(() => _sendInvite = v),
              ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('memberSave'),
              onPressed: _busy ? null : _save,
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reset password, (de)activate and delete.
class _MemberMenu extends ConsumerWidget {
  const _MemberMenu({
    required this.member,
    required this.isAdmin,
    required this.isSelf,
  });

  final Member member;
  final bool isAdmin;
  final bool isSelf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final actions = ref.read(manageActionsProvider);

    Future<void> resetPassword() async {
      final ok = await confirmAction(
        context,
        title: l.resetPassword,
        body: l.resetPasswordConfirm(member.fullName),
        confirmLabel: l.resetPassword,
      );
      if (!ok || !context.mounted) return;
      String? password;
      final done = await runGuarded(
        context,
        () async => password = await actions.resetMemberPassword(member.id),
      );
      if (done && password != null && context.mounted) {
        await showTemporaryPassword(
          context,
          name: member.fullName,
          password: password!,
        );
      }
    }

    Future<void> toggleActive() async {
      final ok = await runGuarded(
        context,
        () => actions.setMemberActive(member.id, active: !member.active),
        success: l.saved,
      );
      if (ok && context.mounted) Navigator.of(context).pop();
    }

    Future<void> delete() async {
      final ok = await confirmDelete(
        context,
        name: member.fullName,
        body: l.deleteMemberBody(member.fullName),
      );
      if (!ok || !context.mounted) return;
      final done = await runGuarded(
        context,
        () => actions.deleteMember(member.id),
        success: l.deleted,
      );
      if (done && context.mounted) Navigator.of(context).pop();
    }

    return PopupMenuButton<VoidCallback>(
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(value: resetPassword, child: Text(l.resetPassword)),
        if (!isSelf)
          PopupMenuItem(
            value: toggleActive,
            child: Text(member.active ? l.deactivate : l.reactivate),
          ),
        if (isAdmin && !isSelf)
          PopupMenuItem(
            value: delete,
            child: Text(
              l.delete,
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
      ],
    );
  }
}

/// Shows the temporary password once, with a copy button.
Future<void> showTemporaryPassword(
  BuildContext context, {
  required String name,
  required String password,
}) {
  final l = context.l10n;
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(l.tempPasswordTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.tempPasswordBody(name)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: SelectableText(
              password,
              key: const Key('tempPassword'),
              style: context.text.titleLarge?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: password));
            if (context.mounted) context.showSnack(l.copied);
          },
          icon: const Icon(Icons.copy_rounded),
          label: Text(l.copy),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.done),
        ),
      ],
    ),
  );
}
