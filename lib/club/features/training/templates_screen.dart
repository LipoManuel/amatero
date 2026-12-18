import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import '../manage/manage_ui.dart';
import 'planning_providers.dart';
import '../../core/club_context.dart';

/// Coach/admin: the fixed weekly slots and "Δημιουργία προγράμματος".
class TemplatesScreen extends ConsumerWidget {
  const TemplatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return ManageListScaffold(
      title: l.weeklyTemplates,
      addLabel: l.templateNew,
      onAdd: () => pushForm<void>(context, const _TemplateForm()),
      body: AsyncValueView(
        value: ref.watch(templatesProvider),
        builder: (templates) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            if (templates.isEmpty)
              EmptyNote(l.noTemplates)
            else
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < templates.length; i++) ...[
                      if (i > 0) const Divider(indent: 16, endIndent: 16),
                      _TemplateRow(template: templates[i]),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 16),
            PaddedCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.generateSchedule,
                    style: context.text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.generateScheduleBody,
                    style: context.text.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('generateSchedule'),
                    onPressed: templates.isEmpty
                        ? null
                        : () => _generate(context, ref),
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(l.generateSchedule),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generate(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final today = DateUtils.dateOnly(DateTime.now());
    // Default: until the end of the season (30 June).
    final seasonEnd = DateTime(
      today.month >= 7 ? today.year + 1 : today.year,
      6,
      30,
    );
    final range = await showDateRangePicker(
      context: context,
      firstDate: today.subtract(const Duration(days: 60)),
      lastDate: today.add(const Duration(days: 400)),
      initialDateRange: DateTimeRange(start: today, end: seasonEnd),
    );
    if (range == null || !context.mounted) return;
    var created = 0;
    final ok = await runGuarded(
      context,
      () async => created = await ref
          .read(planningActionsProvider)
          .generateSessions(range.start, range.end),
    );
    if (ok && context.mounted) context.showSnack(l.generatedCount(created));
  }
}

String weekdayName(BuildContext context, int isoWeekday) {
  // 2024-01-01 was a Monday.
  final day = DateTime(2024, 1, isoWeekday);
  return context.formatLongDate(day).split(' ').first;
}

class _TemplateRow extends ConsumerWidget {
  const _TemplateRow({required this.template});

  final TrainingTemplate template;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = template;
    return ListTile(
      onTap: () => pushForm<void>(context, _TemplateForm(template: t)),
      leading: CircleAvatar(
        backgroundColor: AppColors.blue.withValues(
          alpha: t.active ? 0.12 : 0.04,
        ),
        child: Text(
          weekdayName(context, t.weekday).substring(0, 2),
          style: TextStyle(
            color: t.active ? AppColors.blue : AppColors.muted,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      title: Text(
        '${weekdayName(context, t.weekday)} · '
        '${TrainingTemplate.formatMinutes(t.startMinutes)}–'
        '${TrainingTemplate.formatMinutes(t.endMinutes)}',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        [
          t.place,
          if ((t.defaultFocus ?? '').isNotEmpty) t.defaultFocus!,
          if (!t.active) l.inactive,
        ].join(' · '),
      ),
      trailing: IconButton(
        tooltip: l.delete,
        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
        onPressed: () async {
          final ok = await confirmDelete(
            context,
            name: weekdayName(context, t.weekday),
          );
          if (ok && context.mounted) {
            await runGuarded(
              context,
              () => ref.read(planningActionsProvider).deleteTemplate(t.id),
              success: l.deleted,
            );
          }
        },
      ),
    );
  }
}

class _TemplateForm extends ConsumerStatefulWidget {
  const _TemplateForm({this.template});

  final TrainingTemplate? template;

  @override
  ConsumerState<_TemplateForm> createState() => _TemplateFormState();
}

class _TemplateFormState extends ConsumerState<_TemplateForm> {
  final _formKey = GlobalKey<FormState>();
  late var _weekday = widget.template?.weekday ?? DateTime.monday;
  late var _start = _time(widget.template?.startMinutes ?? 19 * 60 + 30);
  late var _end = _time(widget.template?.endMinutes ?? 21 * 60);
  late final _place = TextEditingController(
    text: widget.template?.place ?? ourHomeGround(),
  );
  late final _focus = TextEditingController(
    text: widget.template?.defaultFocus,
  );
  late var _validFrom =
      widget.template?.validFrom ?? DateUtils.dateOnly(DateTime.now());
  late DateTime? _validTo = widget.template?.validTo;
  late var _active = widget.template?.active ?? true;

  static TimeOfDay _time(int minutes) =>
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  static int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  @override
  void dispose() {
    _place.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l = context.l10n;
    if (_minutes(_end) <= _minutes(_start)) {
      context.showSnack(l.endBeforeStart);
      return;
    }
    final navigator = Navigator.of(context);
    final ok = await runGuarded(
      context,
      () => ref
          .read(planningActionsProvider)
          .saveTemplate(
            TrainingTemplate(
              id: widget.template?.id ?? '',
              weekday: _weekday,
              startMinutes: _minutes(_start),
              endMinutes: _minutes(_end),
              place: _place.text.trim(),
              defaultFocus: _focus.text.trim().isEmpty
                  ? null
                  : _focus.text.trim(),
              validFrom: _validFrom,
              validTo: _validTo,
              active: _active,
            ),
          ),
      success: l.saved,
    );
    if (ok) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.template == null ? l.templateNew : l.templateEdit),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            DropdownButtonFormField<int>(
              initialValue: _weekday,
              decoration: InputDecoration(labelText: l.fieldWeekday),
              items: [
                for (var d = 1; d <= 7; d++)
                  DropdownMenuItem(
                    value: d,
                    child: Text(weekdayName(context, d)),
                  ),
              ],
              onChanged: (v) => setState(() => _weekday = v ?? _weekday),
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
                      final t = await pickTime(context, _start);
                      if (t != null) setState(() => _start = t);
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
                      final t = await pickTime(context, _end);
                      if (t != null) setState(() => _end = t);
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
            Row(
              children: [
                Expanded(
                  child: PickerField(
                    label: l.fieldValidFrom,
                    value: context.formatNumericDate(_validFrom),
                    onTap: () async {
                      final d = await pickDate(context, _validFrom);
                      if (d != null) setState(() => _validFrom = d);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PickerField(
                    label: l.fieldValidTo,
                    value: _validTo == null
                        ? '—'
                        : context.formatNumericDate(_validTo!),
                    onTap: () async {
                      final d = await pickDate(context, _validTo ?? _validFrom);
                      setState(() => _validTo = d);
                    },
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.templateActive),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _save, child: Text(l.save)),
          ],
        ),
      ),
    );
  }
}
