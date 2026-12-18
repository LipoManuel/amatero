import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import 'crest.dart';

/// The badge of any team: our club crest, the image the admin uploaded for
/// an opponent, or the round badge with the initial.
///
/// Give [team] when you have it; otherwise the team is looked up in the
/// teams list by [teamId], then by [name].
class TeamCrest extends ConsumerWidget {
  const TeamCrest({
    super.key,
    this.team,
    this.teamId,
    required this.name,
    this.isUs = false,
    this.size = 40,
  });

  final Team? team;
  final String? teamId;
  final String name;
  final bool isUs;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isUs || (team?.isUs ?? false)) return Crest(size: size);
    var found = team;
    if (found == null) {
      final teams = ref.watch(teamsProvider).value ?? const <Team>[];
      found = _find(teams);
    }
    if (found?.isUs ?? false) return Crest(size: size);
    final url = found?.crestUrl;
    if (url == null || url.isEmpty) {
      return OpponentCrest(name: name, size: size);
    }
    return TeamCrestImage(url: url, name: name, size: size);
  }

  Team? _find(List<Team> teams) {
    if (teamId != null && teamId!.isNotEmpty) {
      for (final t in teams) {
        if (t.id == teamId) return t;
      }
    }
    for (final t in teams) {
      if (t.name == name) return t;
    }
    return null;
  }
}

/// A team's crest followed by its name, e.g. for drop-down menus and lists.
class TeamLabel extends StatelessWidget {
  const TeamLabel({
    super.key,
    this.team,
    this.teamId,
    required this.name,
    this.isUs = false,
    this.size = 24,
    this.style,
    this.maxLines = 1,
  });

  final Team? team;
  final String? teamId;
  final String name;
  final bool isUs;
  final double size;
  final TextStyle? style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TeamCrest(
          team: team,
          teamId: teamId,
          name: name,
          isUs: isUs,
          size: size,
        ),
        SizedBox(width: size * 0.4),
        Flexible(
          child: Text(
            name,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    );
  }
}
