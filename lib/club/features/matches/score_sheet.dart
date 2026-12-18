import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions/permissions.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/team_crest.dart';
import '../auth/auth_controller.dart';
import '../manage/manage_providers.dart';
import '../manage/manage_ui.dart';

/// Whether the signed-in user may type the score of [result]: admins any
/// league match, coaches (enterResults) only ours.
bool canEditScore(WidgetRef ref, TeamsResult result) {
  final user = ref.read(authControllerProvider);
  if (user == null) return false;
  if (result is LeagueResult) return user.can(AppAction.editCompetitions);
  if (result is OurLeagueMatch) {
    return user.can(AppAction.enterResults) ||
        user.can(AppAction.editCompetitions);
  }
  return false;
}

/// One match of a league round: two score boxes and «Αποθήκευση». Saving
/// updates the result (ours goes to the match in Αγώνες) and with it the
/// league table.
Future<void> showScoreSheet(BuildContext context, TeamsResult result) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: _ScoreForm(result: result),
    ),
  );
}

class _ScoreForm extends ConsumerStatefulWidget {
  const _ScoreForm({required this.result});

  final TeamsResult result;

  @override
  ConsumerState<_ScoreForm> createState() => _ScoreFormState();
}

class _ScoreFormState extends ConsumerState<_ScoreForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _home;
  late final TextEditingController _away;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    final r = widget.result;
    final (h, a) = switch (r) {
      LeagueResult() => (r.homeScore, r.awayScore),
      OurLeagueMatch() => (r.homeScore, r.awayScore),
      _ => (null, null),
    };
    _home = TextEditingController(text: h?.toString() ?? '');
    _away = TextEditingController(text: a?.toString() ?? '');
  }

  @override
  void dispose() {
    _home.dispose();
    _away.dispose();
    super.dispose();
  }

  String? _validate(String? _) {
    final h = _home.text.trim().isEmpty;
    final a = _away.text.trim().isEmpty;
    return h != a ? context.l10n.cupScoreBoth : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final home = int.tryParse(_home.text.trim());
    final away = int.tryParse(_away.text.trim());
    final actions = ref.read(manageActionsProvider);
    final r = widget.result;
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    final ok = await runGuarded(context, () async {
      switch (r) {
        case LeagueResult():
          await actions.saveLeagueResult(
            LeagueResultInput(
              season: r.season,
              roundLabel: r.roundLabel,
              homeTeamId: r.homeTeamId,
              awayTeamId: r.awayTeamId,
              kickoff: r.kickoff,
              homeScore: home,
              awayScore: away,
            ),
            id: r.id,
          );
        case OurLeagueMatch():
          final isHome = r.match.isHome;
          await actions.setScore(
            r.match.id,
            ourScore: isHome ? home : away,
            theirScore: isHome ? away : home,
          );
      }
    }, success: context.l10n.saved);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final r = widget.result;

    Widget scoreField(String key, _Side side) => Expanded(
      child: Column(
        children: [
          TeamLabel(
            teamId: side.id,
            name: side.name,
            size: 28,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 80,
            child: TextFormField(
              key: Key(key),
              controller: side.controller,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: context.text.headlineSmall,
              validator: _validate,
            ),
          ),
        ],
      ),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.scoreEditTitle,
                style: context.text.titleLarge,
                textAlign: TextAlign.center,
              ),
              Text(
                r.roundLabel,
                style: context.text.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  scoreField(
                    'score_home',
                    _Side(r.homeTeamId, r.homeTeam, _home),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: Text('–', style: TextStyle(fontSize: 24)),
                  ),
                  scoreField(
                    'score_away',
                    _Side(r.awayTeamId, r.awayTeam, _away),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l.scoreEditHint,
                style: context.text.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('score_save'),
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(l.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One team's side of the score form.
class _Side {
  const _Side(this.id, this.name, this.controller);

  final String id;
  final String name;
  final TextEditingController controller;
}
