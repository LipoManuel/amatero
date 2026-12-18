import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../features/manage/manage_ui.dart';
import '../context_ext.dart';
import 'common.dart';

extension AbsenceReasonLabel on AbsenceReason {
  String label(BuildContext context) {
    final l = context.l10n;
    return switch (this) {
      AbsenceReason.injury => l.reasonInjury,
      AbsenceReason.work => l.reasonWork,
      AbsenceReason.school => l.reasonSchool,
      AbsenceReason.personal => l.reasonPersonal,
      AbsenceReason.other => l.reasonOther,
    };
  }
}

/// The member's answer as a small colored badge.
class AnswerBadge extends StatelessWidget {
  const AnswerBadge({super.key, required this.response, this.lateEta});

  final RsvpResponse response;
  final String? lateEta;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return switch (response) {
      RsvpResponse.yes => Pill(label: l.answerYes, color: AppColors.success),
      RsvpResponse.late => Pill(
        label: lateEta == null ? l.answerLate : '${l.answerLate} · $lateEta',
        color: AppColors.blue,
      ),
      RsvpResponse.no => Pill(label: l.answerNo, color: AppColors.danger),
      RsvpResponse.none => Pill(label: l.answerNone),
    };
  }
}

/// "Θα έρθω / Θα αργήσω / Δεν μπορώ" for one session. Late asks for an
/// approximate time, "can't" asks for a reason. Answers close
/// [ClubSettings.rsvpLockHours] before the start (also enforced by the
/// database).
class RsvpChoice extends ConsumerWidget {
  const RsvpChoice({super.key, required this.session, required this.memberId});

  final TrainingSession session;
  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final rows = ref.watch(attendanceProvider).value ?? const <Attendance>[];
    final mine = rows
        .where((a) => a.sessionId == session.id && a.memberId == memberId)
        .firstOrNull;
    final response = mine?.response ?? RsvpResponse.none;
    final settings =
        ref.watch(clubSettingsProvider).value ?? const ClubSettings();
    final note =
        (ref.watch(absenceNotesProvider).value ?? const <AbsenceNote>[])
            .where((n) => n.sessionId == session.id && n.memberId == memberId)
            .firstOrNull;

    if (settings.isLocked(session.start)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: AnswerBadge(response: response, lateEta: mine?.lateEta),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.lock_clock_outlined,
                size: 18,
                color: AppColors.muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l.rsvpLocked(settings.rsvpLockHours),
                  key: const Key('rsvpLockedNote'),
                  style: context.text.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    Future<void> answer(RsvpResponse value) async {
      final controller = ref.read(attendanceProvider.notifier);
      // Tapping the current answer clears it.
      if (value == response) {
        await runGuarded(
          context,
          () => controller.respond(
            sessionId: session.id,
            memberId: memberId,
            response: RsvpResponse.none,
          ),
        );
        return;
      }
      String? eta;
      AbsenceNote? absence;
      if (value == RsvpResponse.late) {
        final picked = await showTimePicker(
          context: context,
          helpText: l.lateEtaTitle,
          cancelText: l.lateEtaSkip,
          initialTime: TimeOfDay.fromDateTime(
            session.start.add(const Duration(minutes: 15)),
          ),
        );
        if (picked != null) {
          String two(int n) => n.toString().padLeft(2, '0');
          eta = '${two(picked.hour)}:${two(picked.minute)}';
        }
      } else if (value == RsvpResponse.no) {
        if (!context.mounted) return;
        absence = await showModalBottomSheet<AbsenceNote>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) =>
              _ReasonSheet(session: session, memberId: memberId, current: note),
        );
        if (absence == null) return; // dismissed: keep the old answer
      }
      if (!context.mounted) return;
      await runGuarded(
        context,
        () => controller.respond(
          sessionId: session.id,
          memberId: memberId,
          response: value,
          lateEta: eta,
          absence: absence,
        ),
      );
    }

    Widget button(
      RsvpResponse value,
      String label,
      IconData icon,
      Color color,
      Key key,
    ) {
      final selected = response == value;
      final text = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
      const padding = EdgeInsets.symmetric(horizontal: 8);
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: selected
              ? FilledButton.icon(
                  key: key,
                  onPressed: () => answer(value),
                  icon: Icon(icon, size: 18),
                  label: text,
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: AppColors.white,
                    padding: padding,
                  ),
                )
              : OutlinedButton.icon(
                  key: key,
                  onPressed: () => answer(value),
                  icon: Icon(icon, size: 18),
                  label: text,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: color,
                    padding: padding,
                  ),
                ),
        ),
      );
    }

    final reasonText = note == null
        ? null
        : [
            note.reason.label(context),
            if ((note.comment ?? '').isNotEmpty) note.comment!,
          ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            button(
              RsvpResponse.yes,
              l.rsvpYes,
              Icons.check_rounded,
              AppColors.success,
              const Key('rsvpYes'),
            ),
            button(
              RsvpResponse.late,
              l.rsvpLate,
              Icons.schedule_rounded,
              AppColors.blue,
              const Key('rsvpLate'),
            ),
            button(
              RsvpResponse.no,
              l.rsvpNo,
              Icons.close_rounded,
              AppColors.danger,
              const Key('rsvpNo'),
            ),
          ],
        ),
        if (response == RsvpResponse.late && mine?.lateEta != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              l.lateEtaShort(mine!.lateEta!),
              style: context.text.bodySmall?.copyWith(color: AppColors.blue),
            ),
          ),
        if (response == RsvpResponse.no && reasonText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              reasonText,
              style: context.text.bodySmall?.copyWith(color: AppColors.danger),
            ),
          ),
      ],
    );
  }
}

class _ReasonSheet extends StatefulWidget {
  const _ReasonSheet({
    required this.session,
    required this.memberId,
    this.current,
  });

  final TrainingSession session;
  final String memberId;
  final AbsenceNote? current;

  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<_ReasonSheet> {
  late AbsenceReason? _reason = widget.current?.reason;
  late final _comment = TextEditingController(text: widget.current?.comment);

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.absenceTitle,
            style: context.text.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in AbsenceReason.values)
                ChoiceChip(
                  key: Key('reason-${r.name}'),
                  label: Text(r.label(context)),
                  selected: _reason == r,
                  onSelected: (_) => setState(() => _reason = r),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _comment,
            maxLines: 2,
            decoration: InputDecoration(labelText: l.absenceComment),
          ),
          const SizedBox(height: 6),
          Text(
            l.absenceVisibleTo,
            style: context.text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('reasonSave'),
            onPressed: _reason == null
                ? null
                : () => Navigator.of(context).pop(
                    AbsenceNote(
                      sessionId: widget.session.id,
                      memberId: widget.memberId,
                      reason: _reason!,
                      comment: _comment.text.trim().isEmpty
                          ? null
                          : _comment.text.trim(),
                    ),
                  ),
            child: Text(l.save),
          ),
        ],
      ),
    );
  }
}
