import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../context_ext.dart';

/// Stacked bar plus "X έρχονται · Y όχι · Z δεν απάντησαν".
class AttendanceBar extends StatelessWidget {
  const AttendanceBar({super.key, required this.summary});

  final AttendanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final parts = [
      (summary.yes, AppColors.success),
      (summary.no, AppColors.danger),
      (summary.none, AppColors.border),
    ].where((p) => p.$1 > 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: SizedBox(
            height: 8,
            child: Row(
              children: [
                if (summary.total == 0)
                  const Expanded(child: ColoredBox(color: AppColors.border)),
                for (final (count, color) in parts)
                  Expanded(
                    flex: count,
                    child: ColoredBox(color: color),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.l10n.attendanceSummary(summary.yes, summary.no, summary.none),
          style: context.text.bodySmall?.copyWith(color: AppColors.muted),
        ),
      ],
    );
  }
}

/// "Θα έρθω" / "Δεν μπορώ" toggle. Tapping the selected one clears it.
class RsvpButtons extends StatelessWidget {
  const RsvpButtons({
    super.key,
    required this.response,
    required this.onChanged,
    this.keyPrefix = 'rsvp',
  });

  final RsvpResponse response;
  final ValueChanged<RsvpResponse> onChanged;

  /// Keys are `<prefix>Yes` and `<prefix>No`.
  final String keyPrefix;

  void _toggle(RsvpResponse value) =>
      onChanged(response == value ? RsvpResponse.none : value);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Row(
      children: [
        Expanded(
          child: _RsvpButton(
            key: Key('${keyPrefix}Yes'),
            label: l.rsvpYes,
            icon: Icons.check_rounded,
            color: AppColors.success,
            selected: response == RsvpResponse.yes,
            onPressed: () => _toggle(RsvpResponse.yes),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _RsvpButton(
            key: Key('${keyPrefix}No'),
            label: l.rsvpNo,
            icon: Icons.close_rounded,
            color: AppColors.danger,
            selected: response == RsvpResponse.no,
            onPressed: () => _toggle(RsvpResponse.no),
          ),
        ),
      ],
    );
  }
}

class _RsvpButton extends StatelessWidget {
  const _RsvpButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final text = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    if (selected) {
      return FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: text,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: AppColors.white,
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: text,
      style: OutlinedButton.styleFrom(foregroundColor: color),
    );
  }
}

/// Shown to players instead of the totals: only the coach, the management
/// and the captain see who is coming (migration 0013).
class AttendancePrivateNote extends StatelessWidget {
  const AttendancePrivateNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const Key('attendancePrivateNote'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.visibility_off_outlined,
          size: 18,
          color: AppColors.muted,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            context.l10n.attendancePrivateNote,
            style: context.text.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}
