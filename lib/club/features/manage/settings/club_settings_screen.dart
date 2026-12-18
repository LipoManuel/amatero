import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/widgets/common.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';

/// Admin: club settings (yellow-card threshold, when answers close).
class ClubSettingsScreen extends ConsumerWidget {
  const ClubSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: AsyncValueView(
        value: ref.watch(clubSettingsProvider),
        builder: (settings) {
          Future<void> save(ClubSettings next) => runGuarded(
            context,
            () => ref.read(manageActionsProvider).saveSettings(next),
            success: l.saved,
          );
          ClubSettings copy({int? yellows, int? lock}) => ClubSettings(
            yellowsPerSuspension: yellows ?? settings.yellowsPerSuspension,
            rsvpLockHours: lock ?? settings.rsvpLockHours,
            lockHoursSupported: settings.lockHoursSupported,
            matchRsvpLockHours: settings.matchRsvpLockHours,
          );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _StepperCard(
                title: l.yellowsSetting,
                hint: l.yellowsSettingHint,
                value: '${settings.yellowsPerSuspension}',
                valueKey: const Key('yellowsValue'),
                onMinus: settings.yellowsPerSuspension <= 1
                    ? null
                    : () => save(
                        copy(yellows: settings.yellowsPerSuspension - 1),
                      ),
                onPlus: settings.yellowsPerSuspension >= 20
                    ? null
                    : () => save(
                        copy(yellows: settings.yellowsPerSuspension + 1),
                      ),
              ),
              const SizedBox(height: 12),
              _StepperCard(
                title: l.rsvpLockSetting,
                hint: settings.lockHoursSupported
                    ? l.rsvpLockHint
                    : l.lockNeeds0007,
                value: l.hoursValue(settings.rsvpLockHours),
                valueKey: const Key('lockValue'),
                onMinus:
                    !settings.lockHoursSupported || settings.rsvpLockHours <= 0
                    ? null
                    : () => save(copy(lock: settings.rsvpLockHours - 1)),
                onPlus:
                    !settings.lockHoursSupported || settings.rsvpLockHours >= 48
                    ? null
                    : () => save(copy(lock: settings.rsvpLockHours + 1)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StepperCard extends StatelessWidget {
  const _StepperCard({
    required this.title,
    required this.hint,
    required this.value,
    required this.valueKey,
    required this.onMinus,
    required this.onPlus,
  });

  final String title;
  final String hint;
  final String value;
  final Key valueKey;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return PaddedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: context.text.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hint,
            style: context.text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                onPressed: onMinus,
                icon: const Icon(Icons.remove_rounded),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  value,
                  key: valueKey,
                  style: context.text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton.filledTonal(
                onPressed: onPlus,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
