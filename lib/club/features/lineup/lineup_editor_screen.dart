import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';
import '../manage/manage_providers.dart';
import '../manage/manage_ui.dart';
import 'lineup_pitch.dart';
import '../../core/club_context.dart';

/// Where a dragged player comes from.
enum _Zone { pitch, bench, out }

class _Drag {
  const _Drag(this.id, this.from);

  final String id;
  final _Zone from;
}

/// The coach picks the formation, places the starting eleven on the pitch,
/// keeps the substitutes beside it and publishes it to the players.
/// Starters + substitutes are the squad of the match.
class LineupEditorScreen extends ConsumerStatefulWidget {
  const LineupEditorScreen({super.key, required this.matchId});

  final String matchId;

  @override
  ConsumerState<LineupEditorScreen> createState() => _LineupEditorScreenState();
}

class _LineupEditorScreenState extends ConsumerState<LineupEditorScreen> {
  var _ready = false;
  var _formation = Formation.fallback;
  var _starters = <String, LineupSpot>{};
  var _subs = <String>[];
  var _dirty = false;
  var _busy = false;

  /// First of two taps: the card waiting for a partner to swap with.
  _Drag? _selected;

  final _pitchKey = GlobalKey();

  // ---- Loading ----

  void _init(SquadCall? call, List<Member> players) {
    _ready = true;
    final byId = {for (final p in players) p.id: p};
    _formation = Formation.byLabel(call?.formation) ?? Formation.fallback;
    final squad = (call?.memberIds ?? const <String>{})
        .where(byId.containsKey)
        .toSet();
    if (call != null && call.hasLineup) {
      _starters = {
        for (final e in call.lineup.entries)
          if (byId.containsKey(e.key)) e.key: e.value,
      };
    } else {
      // No lineup yet: a first eleven from the squad, by position.
      _starters = autoLineup(_formation, [
        for (final p in players)
          if (squad.contains(p.id)) p,
      ]);
    }
    _subs = [
      for (final p in players)
        if (squad.contains(p.id) && !_starters.containsKey(p.id)) p.id,
    ];
  }

  // ---- Changes ----

  void _change(VoidCallback fn) => setState(() {
    fn();
    _dirty = true;
    _selected = null;
  });

  void _setFormation(Formation f) => _change(() {
    _formation = f;
    _starters = applyFormation(_starters, f);
  });

  void _resetPositions() => _setFormation(_formation);

  void _toBench(String id, {int? at}) {
    _starters.remove(id);
    _subs.remove(id);
    _subs.insert((at ?? _subs.length).clamp(0, _subs.length), id);
  }

  /// [drag] dropped on the starter [targetId].
  void _dropOnStarter(_Drag drag, String targetId) => _change(() {
    final target = _starters[targetId]!;
    switch (drag.from) {
      case _Zone.pitch:
        final mine = _starters[drag.id]!;
        _starters[drag.id] = target;
        _starters[targetId] = mine;
      case _Zone.bench:
        final i = _subs.indexOf(drag.id);
        _subs.remove(drag.id);
        _starters.remove(targetId);
        _starters[drag.id] = target;
        _toBench(targetId, at: i);
      case _Zone.out:
        _starters.remove(targetId);
        _starters[drag.id] = target;
        _toBench(targetId);
    }
  });

  /// [drag] dropped on the substitute [targetId].
  void _dropOnSub(_Drag drag, String targetId) {
    switch (drag.from) {
      case _Zone.pitch:
        return _dropOnStarter(_Drag(targetId, _Zone.bench), drag.id);
      case _Zone.bench:
        return _change(() {
          final at = _subs.indexOf(targetId);
          _subs.remove(drag.id);
          _subs.insert(at.clamp(0, _subs.length), drag.id);
        });
      case _Zone.out:
        return _change(() => _toBench(drag.id, at: _subs.indexOf(targetId)));
    }
  }

  void _dropOnBench(_Drag drag) {
    if (drag.from == _Zone.bench) return;
    _change(() => _toBench(drag.id));
  }

  void _dropOnOut(_Drag drag) {
    if (drag.from == _Zone.out) return;
    _change(() {
      _starters.remove(drag.id);
      _subs.remove(drag.id);
    });
  }

  /// [drag] dropped on an empty place of the formation.
  void _dropOnSpot(_Drag drag, LineupSpot spot) => _change(() {
    _subs.remove(drag.id);
    _starters.remove(drag.id);
    _starters[drag.id] = spot;
  });

  /// [drag] dropped on the grass at [globalPoint].
  void _dropOnPitch(_Drag drag, Offset globalPoint) {
    final box = _pitchKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final (x, y) = PitchGeometry(
      box.size,
    ).toPitch(box.globalToLocal(globalPoint));
    if (drag.from == _Zone.pitch) {
      return _change(
        () => _starters[drag.id] = _starters[drag.id]!.movedTo(x, y),
      );
    }
    if (_starters.length >= 11) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.lineupPitchFull)));
      return;
    }
    _dropOnSpot(drag, LineupSpot(slot: slotAt(x, y), x: x, y: y));
  }

  void _tap(_Drag tapped) {
    if (tapped.from == _Zone.out) {
      return _change(() => _toBench(tapped.id));
    }
    final first = _selected;
    if (first == null || first.id == tapped.id) {
      setState(() => _selected = first == null ? tapped : null);
      return;
    }
    if (tapped.from == _Zone.pitch) {
      _dropOnStarter(first, tapped.id);
    } else {
      _dropOnSub(first, tapped.id);
    }
  }

  // ---- Saving ----

  LineupInput get _input => LineupInput(
    formation: _formation.label,
    starters: {..._starters},
    substitutes: [..._subs],
  );

  Future<void> _save({required bool publish}) async {
    final l = context.l10n;
    if (publish && _starters.length < 11) {
      final go = await confirmAction(
        context,
        title: l.lineupShortTitle,
        body: l.lineupShortBody(_starters.length),
        confirmLabel: l.lineupPublish,
      );
      if (!go || !mounted) return;
    }
    setState(() => _busy = true);
    final actions = ref.read(manageActionsProvider);
    final ok = await runGuarded(
      context,
      () => publish
          ? actions.publishLineup(widget.matchId, _input)
          : actions.saveLineup(widget.matchId, _input),
      success: publish ? l.lineupPublished : l.saved,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _dirty = false;
    });
  }

  Future<void> _confirmLeave() async {
    final l = context.l10n;
    final navigator = Navigator.of(context);
    final leave = await confirmAction(
      context,
      title: l.lineupDiscardTitle,
      body: l.lineupDiscardBody,
      confirmLabel: l.lineupDiscard,
    );
    if (leave && mounted) {
      setState(() => _dirty = false);
      navigator.pop();
    }
  }

  // ---- UI ----

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final members = ref.watch(membersProvider);
    final matches = ref.watch(matchesProvider);
    final calls = ref.watch(squadCallsProvider);
    final match = matches.value
        ?.where((m) => m.id == widget.matchId)
        .firstOrNull;

    if (!_ready && members.hasValue && calls.hasValue) {
      final players = members.value!.where(countsInAttendance).toList()
        ..sort(
          (a, b) => (a.shirtNumber ?? 999).compareTo(b.shirtNumber ?? 999),
        );
      _init(
        calls.value!.where((c) => c.matchId == widget.matchId).firstOrNull,
        players,
      );
    }

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.lineupEditTitle),
          actions: [
            IconButton(
              tooltip: l.lineupResetPositionsHint,
              icon: const Icon(Icons.restart_alt_rounded),
              onPressed: _ready ? _resetPositions : null,
            ),
          ],
        ),
        body: AsyncValueView(
          value: members,
          builder: (all) {
            if (!_ready || match == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final players = all.where(countsInAttendance).toList()
              ..sort(
                (a, b) =>
                    (a.shirtNumber ?? 999).compareTo(b.shirtNumber ?? 999),
              );
            return _body(context, match, players);
          },
        ),
        bottomNavigationBar: _ready && match != null
            ? _bottomBar(context, match)
            : null,
      ),
    );
  }

  Widget _body(BuildContext context, FootballMatch match, List<Member> all) {
    final l = context.l10n;
    final byId = {for (final m in all) m.id: m};
    final out = [
      for (final m in all)
        if (!_starters.containsKey(m.id) && !_subs.contains(m.id)) m,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 860;
        final pitch = PitchPanel(
          title: l.lineupStarting,
          trailing: PitchSummary(
            formation: _formation.label,
            count: _starters.length,
          ),
          child: _pitch(context, byId, wide: wide),
        );
        final side = [
          _bench(context, byId, wide: wide),
          const SizedBox(height: 12),
          _outList(context, out),
        ];
        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
            _header(context, match),
            const SizedBox(height: 10),
            _formationPicker(context),
            const SizedBox(height: 10),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: pitch),
                  const SizedBox(width: 12),
                  SizedBox(width: 300, child: Column(children: side)),
                ],
              )
            else ...[
              pitch,
              const SizedBox(height: 12),
              ...side,
            ],
            const SizedBox(height: 10),
            _legend(context),
            const SizedBox(height: 6),
            Text(l.lineupDragHint, style: context.text.bodySmall),
          ],
        );
      },
    );
  }

  Widget _header(BuildContext context, FootballMatch match) {
    final l = context.l10n;
    final published = match.squadPublished;
    final (label, color) = switch ((published, _dirty)) {
      (false, false) => (l.lineupStatusDraft, AppColors.muted),
      (false, true) => (l.lineupStatusUnsavedDraft, AppColors.muted),
      (true, false) => (l.lineupStatusPublished, AppColors.success),
      (true, true) => (l.lineupStatusUnpublishedChanges, AppColors.danger),
    };
    return PaddedCard(
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${match.competition.label(l)} · ${match.roundLabel} · '
                '${context.formatShortDate(match.kickoff)} '
                '${context.formatTime(match.kickoff)}',
                style: context.text.bodySmall,
              ),
              Text(
                match.isHome
                    ? '${ourClubName()} – ${match.opponent}'
                    : '${match.opponent} – ${ourClubName()}',
                style: context.text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Pill(label: label, color: color),
        ],
      ),
    );
  }

  Widget _formationPicker(BuildContext context) {
    final l = context.l10n;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(l.lineupFormation, style: context.text.labelLarge),
        for (final f in Formation.all)
          ChoiceChip(
            label: Text(f.label),
            selected: f.label == _formation.label,
            onSelected: (_) => _setFormation(f),
          ),
      ],
    );
  }

  Widget _pitch(
    BuildContext context,
    Map<String, Member> byId, {
    required bool wide,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final size = Size(w, w / (wide ? 1.3 : .68));
        final g = PitchGeometry(size);
        final free = emptySpots(_starters, _formation);
        // Far players first, so nearer cards are drawn on top.
        final starters = _starters.entries.toList()
          ..sort((a, b) => a.value.y.compareTo(b.value.y));

        Positioned place(LineupSpot s, Widget child) {
          final c = g.toScreen(s.x, s.y);
          final cw = g.cardWidth(s.y);
          return Positioned(
            left: c.dx - cw * .75,
            top: c.dy - (4 + cw * 2 / 3),
            child: child,
          );
        }

        return DragTarget<_Drag>(
          onAcceptWithDetails: (d) => _dropOnPitch(d.data, d.offset),
          builder: (context, _, _) => SizedBox(
            key: _pitchKey,
            width: size.width,
            height: size.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: PitchPainter()),
                ),
                for (final s in free)
                  place(
                    s,
                    DragTarget<_Drag>(
                      onAcceptWithDetails: (d) => _dropOnSpot(d.data, s),
                      builder: (context, candidates, _) => EmptySpotMarker(
                        slot: s.slot,
                        width: g.cardWidth(s.y),
                        hover: candidates.isNotEmpty,
                      ),
                    ),
                  ),
                for (final e in starters)
                  place(
                    e.value,
                    _draggableCard(
                      member: byId[e.key],
                      id: e.key,
                      zone: _Zone.pitch,
                      width: g.cardWidth(e.value.y),
                      slot: e.value.slot,
                      onDrop: (d) => _dropOnStarter(d, e.key),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _draggableCard({
    required Member? member,
    required String id,
    required _Zone zone,
    required double width,
    required void Function(_Drag) onDrop,
    Position? slot,
    bool dark = true,
  }) {
    if (member == null) return const SizedBox.shrink();
    final data = _Drag(id, zone);
    final selected = _selected?.id == id;
    Widget card({bool hover = false, Key? key}) => LineupCard(
      key: key,
      member: member,
      width: width,
      slot: slot,
      showFit: slot != null,
      selected: selected,
      dropHover: hover,
      dark: dark,
    );
    final feedback = Material(
      type: MaterialType.transparency,
      child: Transform.translate(
        offset: Offset(-width * .75, -(4 + width * 2 / 3)),
        child: Opacity(opacity: .9, child: card()),
      ),
    );

    return DragTarget<_Drag>(
      onWillAcceptWithDetails: (d) => d.data.id != id,
      onAcceptWithDetails: (d) => onDrop(d.data),
      builder: (context, candidates, _) {
        final child = GestureDetector(
          onTap: () => _tap(data),
          child: card(hover: candidates.isNotEmpty, key: Key('lineupCard-$id')),
        );
        final ghost = Opacity(opacity: .3, child: card());
        return zone == _Zone.pitch
            ? Draggable<_Drag>(
                data: data,
                dragAnchorStrategy: pointerDragAnchorStrategy,
                feedback: feedback,
                childWhenDragging: ghost,
                child: child,
              )
            : LongPressDraggable<_Drag>(
                data: data,
                delay: const Duration(milliseconds: 150),
                dragAnchorStrategy: pointerDragAnchorStrategy,
                feedback: feedback,
                childWhenDragging: ghost,
                child: child,
              );
      },
    );
  }

  Widget _box(
    BuildContext context, {
    required String title,
    required int count,
    required Widget child,
  }) {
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
              Text('$count', style: context.text.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _bench(
    BuildContext context,
    Map<String, Member> byId, {
    required bool wide,
  }) {
    final l = context.l10n;
    const cw = 58.0;
    final cards = [
      for (final id in _subs)
        _draggableCard(
          member: byId[id],
          id: id,
          zone: _Zone.bench,
          width: cw,
          dark: false,
          onDrop: (d) => _dropOnSub(d, id),
        ),
    ];
    return _box(
      context,
      title: l.lineupSubstitutes,
      count: _subs.length,
      child: DragTarget<_Drag>(
        onWillAcceptWithDetails: (d) => d.data.from != _Zone.bench,
        onAcceptWithDetails: (d) => _dropOnBench(d.data),
        builder: (context, candidates, _) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 120),
          decoration: BoxDecoration(
            color: candidates.isNotEmpty
                ? AppColors.blue.withValues(alpha: .08)
                : null,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(4),
          child: cards.isEmpty
              ? Center(
                  child: Text(
                    l.lineupBenchEmpty,
                    style: context.text.bodySmall,
                  ),
                )
              : wide
              ? Wrap(spacing: 4, runSpacing: 10, children: cards)
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: cards,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _outList(BuildContext context, List<Member> out) {
    final l = context.l10n;
    return _box(
      context,
      title: l.lineupNotInSquad,
      count: out.length,
      child: DragTarget<_Drag>(
        onWillAcceptWithDetails: (d) => d.data.from != _Zone.out,
        onAcceptWithDetails: (d) => _dropOnOut(d.data),
        builder: (context, candidates, _) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            color: candidates.isNotEmpty
                ? AppColors.blue.withValues(alpha: .08)
                : null,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (out.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(l.lineupNobodyOut, style: context.text.bodySmall),
                ),
              for (final m in out) _outRow(context, m),
              const SizedBox(height: 4),
              Text(l.lineupAddHint, style: context.text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }

  Widget _outRow(BuildContext context, Member m) {
    final l = context.l10n;
    final tile = ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: NumberAvatar(number: m.shirtNumber ?? 0, size: 32),
      title: Text(m.fullName),
      subtitle: Text(
        m.shownFavouritePositions.map((p) => p.abbreviation(l)).join(' · '),
      ),
      trailing: Wrap(
        spacing: 4,
        children: [
          for (final tag in m.tags.where((t) => t != MemberTag.captain))
            Pill(label: tag.label(l), color: AppColors.danger),
        ],
      ),
      onTap: () => _tap(_Drag(m.id, _Zone.out)),
    );
    return LongPressDraggable<_Drag>(
      data: _Drag(m.id, _Zone.out),
      delay: const Duration(milliseconds: 150),
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Material(
        type: MaterialType.transparency,
        child: Transform.translate(
          offset: const Offset(-58 * .75, -(4 + 58 * 2 / 3)),
          child: LineupCard(member: m, width: 58, dark: false),
        ),
      ),
      childWhenDragging: Opacity(opacity: .4, child: tile),
      child: tile,
    );
  }

  Widget _legend(BuildContext context) {
    Widget item(PositionFit fit) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: fitColor(fit),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(fitLabel(fit, context), style: context.text.bodySmall),
      ],
    );
    return Wrap(
      spacing: 14,
      runSpacing: 4,
      children: [for (final f in PositionFit.values) item(f)],
    );
  }

  Widget _bottomBar(BuildContext context, FootballMatch match) {
    final l = context.l10n;
    final published = match.squadPublished;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          children: [
            if (!published) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy || !_dirty
                      ? null
                      : () => _save(publish: false),
                  child: Text(l.lineupSaveDraft),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: FilledButton.icon(
                key: const Key('lineupPublish'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.red),
                onPressed: _busy || (published && !_dirty)
                    ? null
                    : () => _save(publish: true),
                icon: const Icon(Icons.campaign_rounded),
                label: Text(
                  published ? l.lineupUpdatePublished : l.lineupPublish,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
