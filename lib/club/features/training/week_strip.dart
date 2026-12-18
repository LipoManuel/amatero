import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/context_ext.dart';

/// Monday–Sunday of the current week. A blue dot marks training days and a
/// red dot marks match days.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.trainingDays,
    required this.matchDays,
  });

  final Set<DateTime> trainingDays;
  final Set<DateTime> matchDays;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final monday = DateTime(
      today.year,
      today.month,
      today.day - today.weekday + 1,
    );
    final days = [
      for (var i = 0; i < 7; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];
    final l = context.l10n;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
        child: Column(
          children: [
            Row(
              children: [
                for (final day in days)
                  Expanded(
                    child: _DayCell(
                      day: day,
                      isToday: day == today,
                      hasTraining: trainingDays.contains(day),
                      hasMatch: matchDays.contains(day),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _Dot(color: AppColors.blue),
                const SizedBox(width: 4),
                Text(l.legendTraining, style: context.text.bodySmall),
                const SizedBox(width: 16),
                const _Dot(color: AppColors.red),
                const SizedBox(width: 4),
                Text(l.legendMatch, style: context.text.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isToday,
    required this.hasTraining,
    required this.hasMatch,
  });

  final DateTime day;
  final bool isToday;
  final bool hasTraining;
  final bool hasMatch;

  @override
  Widget build(BuildContext context) {
    final foreground = isToday ? AppColors.white : AppColors.text;
    return Column(
      children: [
        Text(
          context.formatWeekdayShort(day),
          style: context.text.labelSmall?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 4),
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isToday ? AppColors.blue : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Text(
            '${day.day}',
            style: context.text.titleSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 6,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (hasTraining) const _Dot(color: AppColors.blue),
              if (hasTraining && hasMatch) const SizedBox(width: 3),
              if (hasMatch) const _Dot(color: AppColors.red),
            ],
          ),
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
