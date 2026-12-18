import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/labels.dart';
import '../../../shared/widgets/common.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';

/// Tick the players called up for a match.
class SquadPickerScreen extends ConsumerStatefulWidget {
  const SquadPickerScreen({
    super.key,
    required this.matchId,
    required this.selected,
  });

  final String matchId;
  final Set<String> selected;

  @override
  ConsumerState<SquadPickerScreen> createState() => _SquadPickerScreenState();
}

class _SquadPickerScreenState extends ConsumerState<SquadPickerScreen> {
  late final _selected = {...widget.selected};
  var _busy = false;

  Future<void> _save() async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final ok = await runGuarded(
      context,
      () => ref.read(manageActionsProvider).setSquad(widget.matchId, _selected),
      success: context.l10n.saved,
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
        title: Text(l.squadEdit),
        actions: [
          TextButton(onPressed: _busy ? null : _save, child: Text(l.save)),
        ],
      ),
      body: AsyncValueView(
        value: ref.watch(membersProvider),
        builder: (members) {
          final players = members.where(countsInAttendance).toList()
            ..sort((a, b) => a.shirtNumber!.compareTo(b.shirtNumber!));
          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 32),
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(l.squadCount(_selected.length)),
              ),
              for (final p in players)
                CheckboxListTile(
                  value: _selected.contains(p.id),
                  onChanged: (v) => setState(
                    () => v == true
                        ? _selected.add(p.id)
                        : _selected.remove(p.id),
                  ),
                  secondary: NumberAvatar(number: p.shirtNumber!, size: 36),
                  title: Text(p.fullName),
                  subtitle: Wrap(
                    spacing: 6,
                    children: [
                      if (p.position != null) Text(p.position!.label(l)),
                      for (final tag in p.tags.where(
                        (t) => t != MemberTag.captain,
                      ))
                        Pill(label: tag.label(l), color: AppColors.danger),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
