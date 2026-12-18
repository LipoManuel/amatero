import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/next_match_card.dart';
import '../auth/auth_controller.dart';
import '../manage/manage_ui.dart';
import 'lineup_editor_screen.dart';
import 'lineup_pitch.dart';

/// The published squad of a match, as the players see it: the starting
/// eleven on the pitch and the substitutes. Coaches get an edit button.
class LineupViewScreen extends ConsumerWidget {
  const LineupViewScreen({super.key, required this.matchId});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final canEdit = user.can(AppAction.pickSquad);
    final match = ref
        .watch(matchesProvider)
        .value
        ?.where((m) => m.id == matchId)
        .firstOrNull;
    final calls = ref.watch(squadCallsProvider).value ?? const <SquadCall>[];
    final call = calls
        .where((c) => c.matchId == matchId && (c.published || canEdit))
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.lineupViewTitle),
        actions: [
          if (canEdit)
            IconButton(
              tooltip: l.lineupEditTitle,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  pushForm<void>(context, LineupEditorScreen(matchId: matchId)),
            ),
        ],
      ),
      body: AsyncValueView(
        value: ref.watch(membersProvider),
        builder: (members) {
          if (match == null) return const SizedBox.shrink();
          final byId = {for (final m in members) m.id: m};
          return LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 860;
              return ListView(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                children: [
                  SizedBox(height: 230, child: NextMatchCard(match: match)),
                  const SizedBox(height: 12),
                  if (call == null || !match.squadPublished && !canEdit)
                    EmptyNote(l.squadNotAnnounced)
                  else ...[
                    if (countsInAttendance(user)) _you(context, user, call),
                    if (call.hasLineup)
                      _lineup(context, call, byId, user, wide: wide)
                    else ...[
                      EmptyNote(l.lineupNoPitch),
                      _subs(
                        context,
                        l.lineupSquadTitle,
                        call.memberIds,
                        byId,
                        user,
                        wide: true,
                      ),
                    ],
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _you(BuildContext context, Member user, SquadCall call) {
    final l = context.l10n;
    final spot = call.lineup[user.id];
    final inSquad = call.memberIds.contains(user.id);
    final (text, color) = spot != null
        ? (l.lineupYouStart, AppColors.success)
        : inSquad
        ? (l.lineupYouSub, AppColors.blue)
        : (l.lineupYouOut, AppColors.muted);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border(left: BorderSide(color: color, width: 6)),
        ),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: context.text.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (spot != null)
              Text(
                l.lineupYourPosition(spot.slot.label(l)),
                style: context.text.bodySmall,
              ),
          ],
        ),
      ),
    );
  }

  Widget _lineup(
    BuildContext context,
    SquadCall call,
    Map<String, Member> byId,
    Member user, {
    required bool wide,
  }) {
    final l = context.l10n;
    final pitch = PitchPanel(
      title: l.lineupStarting,
      trailing: PitchSummary(
        formation: call.formation ?? '',
        count: call.lineup.length,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final size = Size(w, w / (wide ? 1.3 : .68));
          final g = PitchGeometry(size);
          final starters = call.lineup.entries.toList()
            ..sort((a, b) => a.value.y.compareTo(b.value.y));
          return SizedBox(
            width: size.width,
            height: size.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: PitchPainter()),
                ),
                for (final e in starters)
                  if (byId[e.key] case final member?)
                    Builder(
                      builder: (context) {
                        final c = g.toScreen(e.value.x, e.value.y);
                        final cw = g.cardWidth(e.value.y);
                        return Positioned(
                          left: c.dx - cw * .75,
                          top: c.dy - (4 + cw * 2 / 3),
                          child: LineupCard(
                            member: member,
                            width: cw,
                            slot: e.value.slot,
                            highlight: member.id == user.id,
                          ),
                        );
                      },
                    ),
              ],
            ),
          );
        },
      ),
    );
    final subs = _subs(
      context,
      l.lineupSubstitutes,
      call.substituteIds,
      byId,
      user,
      wide: wide,
    );
    if (!wide) {
      return Column(children: [pitch, const SizedBox(height: 12), subs]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: pitch),
        const SizedBox(width: 12),
        SizedBox(width: 300, child: subs),
      ],
    );
  }

  Widget _subs(
    BuildContext context,
    String title,
    Iterable<String> ids,
    Map<String, Member> byId,
    Member user, {
    required bool wide,
  }) {
    final members = ids.map((id) => byId[id]).whereType<Member>().toList()
      ..sort((a, b) => (a.shirtNumber ?? 999).compareTo(b.shirtNumber ?? 999));
    final cards = [
      for (final m in members)
        LineupCard(
          member: m,
          width: 58,
          dark: false,
          highlight: m.id == user.id,
        ),
    ];
    return PaddedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                title,
                style: context.text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Text('${members.length}', style: context.text.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          if (wide)
            Wrap(spacing: 4, runSpacing: 10, children: cards)
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: cards,
              ),
            ),
        ],
      ),
    );
  }
}
