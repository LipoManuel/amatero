import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../data/data_providers.dart';
import '../../data/models/models.dart';
import '../../data/repositories/read_only_backend.dart';
import '../../data/repositories/repositories.dart';
import '../../data/repositories/repository_providers.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'pitch_view.dart';
import 'player_photo.dart';
import 'player_providers.dart';

/// Edits a player's card. The player edits their photo, height, weight and
/// foot; a coach (for players) or an admin also the positions and the date
/// joined.
class PlayerProfileEditScreen extends ConsumerStatefulWidget {
  const PlayerProfileEditScreen({super.key, required this.member});

  final Member member;

  @override
  ConsumerState<PlayerProfileEditScreen> createState() =>
      _PlayerProfileEditScreenState();
}

class _PlayerProfileEditScreenState
    extends ConsumerState<PlayerProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _height = TextEditingController(
    text: widget.member.heightCm?.toString() ?? '',
  );
  late final _weight = TextEditingController(
    text: widget.member.weightKg?.toString() ?? '',
  );
  late PreferredFoot? _foot = widget.member.preferredFoot;
  late DateTime? _joinedOn = widget.member.joinedOn;
  late List<Position> _favourites = [...widget.member.shownFavouritePositions];
  late List<Position> _alternatives = [...widget.member.alternativePositions];
  late String? _photoPath = widget.member.photoPath;
  var _busy = false;

  @override
  void dispose() {
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  /// Favourite → alternative → nothing.
  void _cyclePosition(Position p) {
    setState(() {
      if (_favourites.contains(p)) {
        _favourites = [..._favourites]..remove(p);
        _alternatives = [..._alternatives, p];
      } else if (_alternatives.contains(p)) {
        _alternatives = [..._alternatives]..remove(p);
      } else {
        _favourites = [..._favourites, p];
      }
    });
  }

  Future<void> _pickJoinDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _joinedOn ?? now,
      firstDate: DateTime(1936),
      lastDate: now,
    );
    if (picked != null) setState(() => _joinedOn = picked);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on ReadOnlyFailure {
      if (mounted) context.showSnack(context.l10n.spectatorReadOnly);
    } on AppFailure catch (e) {
      if (mounted) context.showSnack(e.message);
    } catch (_) {
      if (mounted) context.showSnack(context.l10n.genericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _refresh() {
    ref.invalidate(membersProvider);
    if (ref.read(authControllerProvider)?.id == widget.member.id) {
      ref.read(authControllerProvider.notifier).refreshMember();
    }
  }

  Future<void> _pickPhoto() => _run(() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,
      maxHeight: 1200,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final path = await ref
        .read(memberRepositoryProvider)
        .uploadPlayerPhoto(widget.member.id, bytes, file.name);
    _refresh();
    if (!mounted) return;
    setState(() => _photoPath = path);
    context.showSnack(context.l10n.photoUpdated);
  });

  Future<void> _removePhoto() => _run(() async {
    await ref
        .read(memberRepositoryProvider)
        .removePlayerPhoto(widget.member.id);
    _refresh();
    if (mounted) setState(() => _photoPath = null);
  });

  Future<void> _save(bool clubFields) async {
    if (!_formKey.currentState!.validate()) return;
    await _run(() async {
      await ref
          .read(memberRepositoryProvider)
          .updatePlayerProfile(
            widget.member.id,
            PlayerProfileInput(
              heightCm: int.tryParse(_height.text.trim()),
              weightKg: int.tryParse(_weight.text.trim()),
              preferredFoot: _foot,
              joinedOn: _joinedOn,
              favouritePositions: _favourites,
              alternativePositions: _alternatives,
              includeClubFields: clubFields,
            ),
          );
      _refresh();
      if (!mounted) return;
      context.showSnack(context.l10n.saved);
      Navigator.of(context).pop();
    });
  }

  String? Function(String?) _range(int min, int max, String message) =>
      (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return null;
        final n = int.tryParse(text);
        return n == null || n < min || n > max ? message : null;
      };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final me = ref.watch(authControllerProvider);
    final clubFields = canEditClubFields(me, widget.member);
    final preview = widget.member.copyWithProfile(photoPath: () => _photoPath);

    return Scaffold(
      appBar: AppBar(title: Text(l.editPlayerProfile)),
      body: Form(
        key: _formKey,
        // Not a ListView: off-screen fields must stay alive to be validated.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      PlayerPhoto(member: preview, width: 96),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OutlinedButton.icon(
                              key: const Key('pickPlayerPhoto'),
                              onPressed: _busy ? null : _pickPhoto,
                              icon: const Icon(Icons.photo_camera_outlined),
                              label: Text(
                                _photoPath == null ? l.addPhoto : l.changePhoto,
                              ),
                            ),
                            if (_photoPath != null)
                              TextButton.icon(
                                onPressed: _busy ? null : _removePhoto,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                ),
                                icon: const Icon(Icons.delete_outline),
                                label: Text(l.removePhoto),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const Key('playerHeight'),
                          controller: _height,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            labelText: l.heightLabel,
                            suffixText: l.heightUnit,
                          ),
                          validator: _range(
                            PlayerProfileInput.minHeight,
                            PlayerProfileInput.maxHeight,
                            l.heightInvalid(
                              PlayerProfileInput.minHeight,
                              PlayerProfileInput.maxHeight,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          key: const Key('playerWeight'),
                          controller: _weight,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            labelText: l.weightLabel,
                            suffixText: l.weightUnit,
                          ),
                          validator: _range(
                            PlayerProfileInput.minWeight,
                            PlayerProfileInput.maxWeight,
                            l.weightInvalid(
                              PlayerProfileInput.minWeight,
                              PlayerProfileInput.maxWeight,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SectionHeader(title: l.preferredFootLabel),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in PreferredFoot.values)
                        ChoiceChip(
                          label: Text(f.label(l)),
                          selected: _foot == f,
                          // Tapping the chosen one again clears it.
                          onSelected: (on) =>
                              setState(() => _foot = on ? f : null),
                        ),
                    ],
                  ),
                  SectionHeader(title: l.memberSinceLabel),
                  if (clubFields)
                    OutlinedButton.icon(
                      key: const Key('pickJoinDate'),
                      onPressed: _busy ? null : _pickJoinDate,
                      icon: const Icon(Icons.event_outlined),
                      label: Text(
                        _joinedOn == null
                            ? l.pickJoinDate
                            : context.formatNumericDate(_joinedOn!),
                      ),
                    )
                  else
                    Text(
                      _joinedOn == null
                          ? '–'
                          : context.formatNumericDate(_joinedOn!),
                      style: context.text.bodyLarge,
                    ),
                  SectionHeader(title: l.positionsTitle),
                  if (clubFields) ...[
                    Text(
                      l.positionsEditHint,
                      style: context.text.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final pitch = PitchView(
                        favourites: _favourites,
                        alternatives: _alternatives,
                        onTap: clubFields ? _cyclePosition : null,
                      );
                      final legend = PositionsLegend(
                        favourites: _favourites,
                        alternatives: _alternatives,
                      );
                      if (constraints.maxWidth < 420) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(child: SizedBox(width: 260, child: pitch)),
                            const SizedBox(height: 14),
                            legend,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 220, child: pitch),
                          const SizedBox(width: 18),
                          Expanded(child: legend),
                        ],
                      );
                    },
                  ),
                  if (!clubFields) ...[
                    const SizedBox(height: 10),
                    Text(
                      l.clubFieldsCoachOnly,
                      style: context.text.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    key: const Key('playerProfileSave'),
                    onPressed: _busy ? null : () => _save(clubFields),
                    child: Text(l.save),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
