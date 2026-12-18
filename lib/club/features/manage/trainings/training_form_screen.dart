import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';
import '../../../core/club_context.dart';

/// Create ([session] null) or edit a training session.
class TrainingFormScreen extends ConsumerStatefulWidget {
  const TrainingFormScreen({super.key, this.session});

  final TrainingSession? session;

  @override
  ConsumerState<TrainingFormScreen> createState() => _TrainingFormScreenState();
}

class _TrainingFormScreenState extends ConsumerState<TrainingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _date;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late final _place = TextEditingController(
    text: widget.session?.place ?? ourHomeGround(),
  );
  late final _focus = TextEditingController(text: widget.session?.focus);
  late final _note = TextEditingController(text: widget.session?.coachNote);
  late final _bring = TextEditingController(text: widget.session?.bringNotes);
  var _busy = false;

  @override
  void initState() {
    super.initState();
    final s = widget.session;
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _date = s?.date ?? DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    _start = s == null
        ? const TimeOfDay(hour: 19, minute: 30)
        : TimeOfDay.fromDateTime(s.start);
    _end = s == null
        ? const TimeOfDay(hour: 21, minute: 0)
        : TimeOfDay.fromDateTime(s.end);
  }

  @override
  void dispose() {
    _place.dispose();
    _focus.dispose();
    _note.dispose();
    _bring.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l = context.l10n;
    final start = atTime(_date, _start);
    final end = atTime(_date, _end);
    if (!end.isAfter(start)) {
      context.showSnack(l.endBeforeStart);
      return;
    }
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final ok = await runGuarded(
      context,
      () => ref
          .read(manageActionsProvider)
          .saveSession(
            TrainingInput(
              start: start,
              end: end,
              place: _place.text.trim(),
              focus: _focus.text.trim().isEmpty ? null : _focus.text.trim(),
              coachNote: _note.text.trim().isEmpty ? null : _note.text.trim(),
              // Only sent when it was set or changed (column added in 0007).
              bringNotes:
                  _bring.text.trim() == (widget.session?.bringNotes ?? '')
                  ? null
                  : _bring.text.trim(),
            ),
            id: widget.session?.id,
          ),
      success: l.saved,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.session == null ? l.trainingNew : l.trainingEdit),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            PickerField(
              label: l.fieldDate,
              value: context.formatLongDate(_date),
              onTap: () async {
                final picked = await pickDate(context, _date);
                if (picked != null) setState(() => _date = picked);
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PickerField(
                    label: l.fieldStart,
                    value: _start.format(context),
                    icon: Icons.schedule_rounded,
                    onTap: () async {
                      final picked = await pickTime(context, _start);
                      if (picked != null) setState(() => _start = picked);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PickerField(
                    label: l.fieldEnd,
                    value: _end.format(context),
                    icon: Icons.schedule_rounded,
                    onTap: () async {
                      final picked = await pickTime(context, _end);
                      if (picked != null) setState(() => _end = picked);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _place,
              decoration: InputDecoration(labelText: l.fieldPlace),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? l.loginRequiredField : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _focus,
              decoration: InputDecoration(labelText: l.fieldFocus),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              maxLines: 3,
              decoration: InputDecoration(labelText: l.coachNote),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bring,
              maxLines: 2,
              decoration: InputDecoration(labelText: l.fieldBringNotes),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _busy ? null : _save, child: Text(l.save)),
          ],
        ),
      ),
    );
  }
}
