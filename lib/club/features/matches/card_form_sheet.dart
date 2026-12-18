import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';

/// Form for coaches/admins to record a card.
Future<void> showCardFormSheet(
  BuildContext context, {
  required List<Member> players,
  required List<FootballMatch> matches,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _CardForm(players: players, matches: matches),
    ),
  );
}

class _CardForm extends ConsumerStatefulWidget {
  const _CardForm({required this.players, required this.matches});

  final List<Member> players;
  final List<FootballMatch> matches;

  @override
  ConsumerState<_CardForm> createState() => _CardFormState();
}

class _CardFormState extends ConsumerState<_CardForm> {
  final _formKey = GlobalKey<FormState>();
  final _minute = TextEditingController();
  final _reason = TextEditingController();
  final _note = TextEditingController();
  Member? _player;
  FootballMatch? _match;
  var _type = CardType.yellow;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.matches.isNotEmpty) _match = widget.matches.first;
  }

  @override
  void dispose() {
    _minute.dispose();
    _reason.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final l = context.l10n;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await ref
        .read(cardsProvider.notifier)
        .add(
          CardRecord(
            id: '',
            memberId: _player!.id,
            matchId: _match!.id,
            minute: int.parse(_minute.text),
            type: _type,
            reason: _reason.text.trim(),
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          ),
        );
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(l.cardSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String? required(Object? value) =>
        (value == null || (value is String && value.trim().isEmpty))
        ? l.loginRequiredField
        : null;
    final players = [...widget.players]
      ..sort((a, b) => a.shirtNumber!.compareTo(b.shirtNumber!));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.cardFormTitle,
              style: context.text.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<Member>(
              initialValue: _player,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.cardPlayer),
              items: [
                for (final p in players)
                  DropdownMenuItem(
                    value: p,
                    child: Text('#${p.shirtNumber} ${p.fullName}'),
                  ),
              ],
              onChanged: (p) => setState(() => _player = p),
              validator: required,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<FootballMatch>(
              initialValue: _match,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.cardMatch),
              items: [
                for (final m in widget.matches)
                  DropdownMenuItem(
                    value: m,
                    child: Text(
                      '${l.versus(m.opponent)} · '
                      '${context.formatShortDate(m.kickoff)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (m) => setState(() => _match = m),
              validator: required,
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
                    validator: (value) {
                      final minute = int.tryParse(value ?? '');
                      if (minute == null || minute < 1 || minute > 130) {
                        return l.cardMinuteInvalid;
                      }
                      return null;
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
                    onSelectionChanged: (s) => setState(() => _type = s.first),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _reason,
              decoration: InputDecoration(labelText: l.cardReason),
              validator: required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              maxLines: 2,
              decoration: InputDecoration(labelText: l.cardNote),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(l.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
