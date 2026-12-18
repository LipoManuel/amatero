import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/widgets/common.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';

/// Coach: who was actually at [session]. Three states per player:
/// present, absent, not recorded.
class PresenceScreen extends ConsumerWidget {
  const PresenceScreen({super.key, required this.session});

  final TrainingSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final attendance =
        ref.watch(attendanceProvider).value ?? const <Attendance>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(l.markPresence),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(24),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(context.formatLongDate(session.start)),
          ),
        ),
      ),
      body: AsyncValueView(
        value: ref.watch(membersProvider),
        builder: (members) {
          final players = members.where(countsInAttendance).toList()
            ..sort((a, b) => a.shirtNumber!.compareTo(b.shirtNumber!));
          if (players.isEmpty) return Center(child: Text(l.noMembersFound));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: players.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, i) {
              final m = players[i];
              final row = attendance.where(
                (a) => a.sessionId == session.id && a.memberId == m.id,
              );
              final present = row.isEmpty ? null : row.first.present;
              final rsvp = row.isEmpty ? RsvpResponse.none : row.first.response;
              return Card(
                child: ListTile(
                  leading: NumberAvatar(number: m.shirtNumber!, size: 36),
                  title: Text(m.fullName),
                  subtitle: Text(switch (rsvp) {
                    RsvpResponse.yes => l.rsvpYes,
                    RsvpResponse.no => l.rsvpNo,
                    RsvpResponse.late => l.rsvpLate,
                    RsvpResponse.none => '—',
                  }),
                  trailing: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: 1,
                        tooltip: l.present,
                        icon: const Icon(
                          Icons.check_rounded,
                          color: AppColors.success,
                        ),
                      ),
                      ButtonSegment(
                        value: 0,
                        tooltip: l.absent,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.danger,
                        ),
                      ),
                      ButtonSegment(
                        value: -1,
                        tooltip: l.presenceUnknown,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                    ],
                    selected: {present == null ? -1 : (present ? 1 : 0)},
                    onSelectionChanged: (s) => runGuarded(
                      context,
                      () => ref.read(manageActionsProvider).setPresence(
                        session.id,
                        m.id,
                        switch (s.first) {
                          1 => true,
                          0 => false,
                          _ => null,
                        },
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
