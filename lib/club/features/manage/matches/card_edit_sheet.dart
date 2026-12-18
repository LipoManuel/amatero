import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/data_providers.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/labels.dart';
import '../../../shared/widgets/common.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';

/// Add a card to [match], or edit [card].
Future<void> showCardEditSheet(
  BuildContext context, {
  required FootballMatch match,
  CardRecord? card,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _CardEditSheet(match: match, card: card),
  );
}

class _CardEditSheet extends ConsumerStatefulWidget {
  const _CardEditSheet({required this.match, this.card});

  final FootballMatch match;
  final CardRecord? card;

  @override
  ConsumerState<_CardEditSheet> createState() => _CardEditSheetState();
}

class _CardEditSheetState extends ConsumerState<_CardEditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _minute = TextEditingController(
    text: widget.card?.minute.toString(),
  );
  late final _reason = TextEditingController(text: widget.card?.reason);
  late final _note = TextEditingController(text: widget.card?.note);
  late String? _memberId = widget.card?.memberId;
  late var _type = widget.card?.type ?? CardType.yellow;
  var _busy = false;

  @override
  void dispose() {
    _minute.dispose();
    _reason.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final l = context.l10n;
    final navigator = Navigator.of(context);
    final actions = ref.read(manageActionsProvider);
    final card = CardRecord(
      id: widget.card?.id ?? '',
      memberId: _memberId!,
      matchId: widget.match.id,
      minute: int.parse(_minute.text),
      type: _type,
      reason: _reason.text.trim(),
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    final ok = await runGuarded(
      context,
      () => widget.card == null
          ? actions.addCard(card)
          : actions.updateCard(card),
      success: l.cardSaved,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final players =
        (ref.watch(membersProvider).value ?? const <Member>[])
            .where((m) => m.isPlayer)
            .toList()
          ..sort((a, b) => a.shirtNumber!.compareTo(b.shirtNumber!));

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.card == null ? l.cardFormTitle : l.editCard,
                style: context.text.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _memberId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.cardPlayer),
                items: [
                  for (final p in players)
                    DropdownMenuItem(
                      value: p.id,
                      child: Text('#${p.shirtNumber} ${p.fullName}'),
                    ),
                ],
                onChanged: (v) => setState(() => _memberId = v),
                validator: (v) => v == null ? l.loginRequiredField : null,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 110,
                    child: TextFormField(
                      controller: _minute,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(labelText: l.cardMinute),
                      validator: (v) {
                        final n = parseIntOrNull(v ?? '');
                        return n == null || n < 1 || n > 130
                            ? l.cardMinuteInvalid
                            : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SegmentedButton<CardType>(
                      showSelectedIcon: false,
                      segments: [
                        for (final t in CardType.values)
                          ButtonSegment(
                            value: t,
                            icon: CardIcon(type: t),
                            label: Text(t.label(l)),
                          ),
                      ],
                      selected: {_type},
                      onSelectionChanged: (s) =>
                          setState(() => _type = s.first),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reason,
                decoration: InputDecoration(labelText: l.cardReason),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? l.loginRequiredField : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                maxLines: 2,
                decoration: InputDecoration(labelText: l.cardNote),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(l.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
