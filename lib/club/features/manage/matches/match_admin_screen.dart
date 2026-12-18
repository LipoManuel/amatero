import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/data_providers.dart';
import '../../../data/models/models.dart';
import '../../../shared/context_ext.dart';
import '../../../shared/labels.dart';
import '../../../shared/widgets/common.dart';
import '../../auth/auth_controller.dart';
import '../manage_providers.dart';
import '../manage_ui.dart';
import 'card_edit_sheet.dart';
import 'match_form_screen.dart';
import 'squad_picker_screen.dart';
import '../../lineup/lineup_editor_screen.dart';
import '../../../core/club_context.dart';

/// Match day for one fixture: score, squad (pick + publish + who played),
/// goals/assists and cards. Admins can also edit or delete the fixture.
class MatchAdminScreen extends ConsumerWidget {
  const MatchAdminScreen({super.key, required this.matchId});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const SizedBox.shrink();
    final l = context.l10n;
    final matches = ref.watch(matchesProvider).value ?? const <FootballMatch>[];
    final match = matches.where((m) => m.id == matchId).firstOrNull;
    if (match == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final calls = ref.watch(squadCallsProvider).value ?? const <SquadCall>[];
    final call = calls.where((c) => c.matchId == matchId).firstOrNull;
    final events =
        (ref.watch(matchEventsProvider).value ?? const <MatchEvent>[])
            .where((e) => e.matchId == matchId)
            .toList();
    final cards = (ref.watch(cardsProvider).value ?? const <CardRecord>[])
        .where((c) => c.matchId == matchId)
        .toList();
    final byId = {for (final m in members) m.id: m};
    final actions = ref.read(manageActionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(match.roundLabel),
        actions: [
          if (!kOfficialFixtures && user.can(AppAction.editCompetitions)) ...[
            IconButton(
              tooltip: l.edit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  pushForm<void>(context, MatchFormScreen(match: match)),
            ),
            IconButton(
              tooltip: l.delete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final navigator = Navigator.of(context);
                final ok = await confirmDelete(
                  context,
                  name: '${match.roundLabel} · ${match.opponent}',
                );
                if (!ok || !context.mounted) return;
                final done = await runGuarded(
                  context,
                  () => actions.deleteMatch(match.id),
                  success: l.deleted,
                );
                if (done) navigator.pop();
              },
            ),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Header(match: match),
          if (!kOfficialFixtures && user.can(AppAction.enterResults)) ...[
            SectionHeader(title: l.score),
            _ScoreEditor(match: match),
          ],
          if (kOfficialFixtures) ...[
            SectionHeader(title: l.score),
            PaddedCard(
              child: Text(
                match.isPlayed
                    ? '${match.ourScore} – ${match.theirScore} · '
                          'από το φύλλο αγώνα του διαιτητή'
                    : 'Το σκορ ενημερώνεται αυτόματα από το φύλλο αγώνα '
                          'του διαιτητή.',
              ),
            ),
          ],
          if (user.can(AppAction.pickSquad)) ...[
            SectionHeader(
              title: l.squad,
              trailing: Pill(
                label: match.squadPublished
                    ? l.squadPublishedBadge
                    : l.squadDraftBadge,
                color: match.squadPublished
                    ? AppColors.success
                    : AppColors.muted,
              ),
            ),
            _SquadSection(match: match, call: call, byId: byId),
          ],
          if (user.can(AppAction.enterResults)) ...[
            SectionHeader(title: l.goalsAssists),
            _EventsSection(
              match: match,
              events: events,
              byId: byId,
              squad: call?.memberIds ?? const {},
            ),
          ],
          if (user.can(AppAction.recordCards)) ...[
            SectionHeader(
              title: l.teamCards,
              trailing: FilledButton.tonalIcon(
                onPressed: () => showCardEditSheet(context, match: match),
                icon: const Icon(Icons.add_rounded),
                label: Text(l.addCard),
              ),
            ),
            if (cards.isEmpty)
              EmptyNote(l.noCards)
            else
              Card(
                child: Column(
                  children: [
                    for (final c in cards)
                      ListTile(
                        leading: CardIcon(type: c.type, height: 20),
                        title: Text(byId[c.memberId]?.fullName ?? '—'),
                        subtitle: Text(
                          '${l.minuteShort(c.minute)} · ${c.reason}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: l.edit,
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => showCardEditSheet(
                                context,
                                match: match,
                                card: c,
                              ),
                            ),
                            IconButton(
                              tooltip: l.delete,
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () async {
                                final ok = await confirmDelete(
                                  context,
                                  name:
                                      '${c.type.label(l)} · '
                                      '${byId[c.memberId]?.fullName ?? ''}',
                                );
                                if (ok && context.mounted) {
                                  await runGuarded(
                                    context,
                                    () => actions.deleteCard(c.id),
                                    success: l.deleted,
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.match});

  final FootballMatch match;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final home = match.isHome ? ourClubName() : match.opponent;
    final away = match.isHome ? match.opponent : ourClubName();
    return PaddedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${match.competition.label(l)} · ${match.season}',
            style: context.text.labelLarge?.copyWith(
              color: AppColors.blue,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$home – $away',
            style: context.text.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${context.formatLongDate(match.kickoff)} · '
            '${context.formatTime(match.kickoff)}'
            '${match.venue.isEmpty ? '' : ' · ${match.venue}'}',
            style: context.text.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ScoreEditor extends ConsumerStatefulWidget {
  const _ScoreEditor({required this.match});

  final FootballMatch match;

  @override
  ConsumerState<_ScoreEditor> createState() => _ScoreEditorState();
}

class _ScoreEditorState extends ConsumerState<_ScoreEditor> {
  late final _ours = TextEditingController(
    text: widget.match.ourScore?.toString(),
  );
  late final _theirs = TextEditingController(
    text: widget.match.theirScore?.toString(),
  );

  @override
  void dispose() {
    _ours.dispose();
    _theirs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final actions = ref.read(manageActionsProvider);
    Widget field(TextEditingController c, String label, Key key) => SizedBox(
      width: 96,
      child: TextField(
        key: key,
        controller: c,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: label),
      ),
    );

    return PaddedCard(
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          field(_ours, l.ourGoals, const Key('scoreOurs')),
          field(_theirs, l.theirGoals, const Key('scoreTheirs')),
          FilledButton(
            key: const Key('scoreSave'),
            onPressed: () {
              final ours = parseIntOrNull(_ours.text);
              final theirs = parseIntOrNull(_theirs.text);
              if ((ours == null) != (theirs == null)) {
                context.showSnack(l.invalidNumber);
                return;
              }
              runGuarded(
                context,
                () => actions.setScore(
                  widget.match.id,
                  ourScore: ours,
                  theirScore: theirs,
                ),
                success: l.saved,
              );
            },
            child: Text(l.save),
          ),
          if (widget.match.isPlayed)
            TextButton(
              onPressed: () {
                _ours.clear();
                _theirs.clear();
                runGuarded(
                  context,
                  () => actions.setScore(widget.match.id),
                  success: l.saved,
                );
              },
              child: Text(l.clearScore),
            ),
        ],
      ),
    );
  }
}

class _SquadSection extends ConsumerWidget {
  const _SquadSection({
    required this.match,
    required this.call,
    required this.byId,
  });

  final FootballMatch match;
  final SquadCall? call;
  final Map<String, Member> byId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final actions = ref.read(manageActionsProvider);
    final squad =
        (call?.memberIds ?? const <String>{})
            .map((id) => byId[id])
            .whereType<Member>()
            .toList()
          ..sort(
            (a, b) => (a.shirtNumber ?? 999).compareTo(b.shirtNumber ?? 999),
          );
    final started = match.isPlayed || match.kickoff.isBefore(DateTime.now());

    return PaddedCard(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l.squadCount(squad.length)),
                FilledButton.tonalIcon(
                  onPressed: () => pushForm<void>(
                    context,
                    LineupEditorScreen(matchId: match.id),
                  ),
                  icon: const Icon(Icons.sports_soccer_rounded),
                  label: Text(l.lineup),
                ),
                OutlinedButton.icon(
                  onPressed: () => pushForm<void>(
                    context,
                    SquadPickerScreen(
                      matchId: match.id,
                      selected: call?.memberIds ?? const {},
                    ),
                  ),
                  icon: const Icon(Icons.checklist_rounded),
                  label: Text(l.squadEdit),
                ),
                FilledButton(
                  onPressed: () => runGuarded(
                    context,
                    () => actions.setSquadPublished(
                      match.id,
                      published: !match.squadPublished,
                    ),
                    success: l.saved,
                  ),
                  child: Text(
                    match.squadPublished ? l.squadUnpublish : l.squadPublish,
                  ),
                ),
              ],
            ),
          ),
          for (final m in squad)
            started
                ? CheckboxListTile(
                    dense: true,
                    title: Text('#${m.shirtNumber ?? '–'} ${m.fullName}'),
                    subtitle: Text(l.playedLabel),
                    value: call!.playedIds.contains(m.id),
                    onChanged: (v) => runGuarded(
                      context,
                      () =>
                          actions.setPlayed(match.id, m.id, played: v ?? false),
                    ),
                  )
                : ListTile(
                    dense: true,
                    title: Text('#${m.shirtNumber ?? '–'} ${m.fullName}'),
                  ),
        ],
      ),
    );
  }
}

class _EventsSection extends ConsumerWidget {
  const _EventsSection({
    required this.match,
    required this.events,
    required this.byId,
    required this.squad,
  });

  final FootballMatch match;
  final List<MatchEvent> events;
  final Map<String, Member> byId;
  final Set<String> squad;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final actions = ref.read(manageActionsProvider);
    final candidates =
        byId.values
            .where((m) => m.isPlayer && (squad.isEmpty || squad.contains(m.id)))
            .toList()
          ..sort((a, b) => a.shirtNumber!.compareTo(b.shirtNumber!));

    Future<void> add(MatchEventType type) async {
      final event = await showModalBottomSheet<MatchEvent>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) =>
            _EventSheet(matchId: match.id, type: type, players: candidates),
      );
      if (event != null && context.mounted) {
        await runGuarded(
          context,
          () => actions.addMatchEvent(event),
          success: l.saved,
        );
      }
    }

    return PaddedCard(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => add(MatchEventType.goal),
                  icon: const Icon(Icons.sports_soccer_rounded),
                  label: Text(l.eventGoal),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => add(MatchEventType.assist),
                  icon: const Icon(Icons.handshake_outlined),
                  label: Text(l.eventAssist),
                ),
              ],
            ),
          ),
          if (events.isEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                l.noEvents,
                style: context.text.bodySmall?.copyWith(color: AppColors.muted),
              ),
            ),
          for (final e in events)
            ListTile(
              dense: true,
              leading: Icon(
                e.type == MatchEventType.goal
                    ? Icons.sports_soccer_rounded
                    : Icons.handshake_outlined,
                color: AppColors.blue,
              ),
              title: Text(byId[e.memberId]?.fullName ?? '—'),
              subtitle: Text(
                '${e.type == MatchEventType.goal ? l.eventGoal : l.eventAssist}'
                '${e.minute == null ? '' : ' · ${l.minuteShort(e.minute!)}'}',
              ),
              trailing: IconButton(
                tooltip: l.delete,
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => runGuarded(
                  context,
                  () => actions.deleteMatchEvent(e.id),
                  success: l.deleted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EventSheet extends StatefulWidget {
  const _EventSheet({
    required this.matchId,
    required this.type,
    required this.players,
  });

  final String matchId;
  final MatchEventType type;
  final List<Member> players;

  @override
  State<_EventSheet> createState() => _EventSheetState();
}

class _EventSheetState extends State<_EventSheet> {
  final _formKey = GlobalKey<FormState>();
  final _minute = TextEditingController();
  String? _memberId;

  @override
  void dispose() {
    _minute.dispose();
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
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.type == MatchEventType.goal ? l.eventGoal : l.eventAssist,
              style: context.text.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: InputDecoration(labelText: l.cardPlayer),
              items: [
                for (final p in widget.players)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text('#${p.shirtNumber} ${p.fullName}'),
                  ),
              ],
              onChanged: (v) => setState(() => _memberId = v),
              validator: (v) => v == null ? l.loginRequiredField : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _minute,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: l.minuteOptional),
              validator: (v) {
                final n = parseIntOrNull(v ?? '');
                if ((v ?? '').trim().isEmpty) return null;
                return n == null || n < 1 || n > 130
                    ? l.cardMinuteInvalid
                    : null;
              },
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                Navigator.of(context).pop(
                  MatchEvent(
                    id: '',
                    matchId: widget.matchId,
                    memberId: _memberId!,
                    type: widget.type,
                    minute: parseIntOrNull(_minute.text),
                  ),
                );
              },
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
  }
}
