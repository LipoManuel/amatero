import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/external_links.dart';
import '../../shared/labels.dart';
import '../manage/manage_ui.dart';
import 'planning_providers.dart';

/// Create ([exercise] null) or edit an exercise (coach/admin).
class ExerciseFormScreen extends ConsumerStatefulWidget {
  const ExerciseFormScreen({super.key, this.exercise});

  final Exercise? exercise;

  @override
  ConsumerState<ExerciseFormScreen> createState() => _ExerciseFormScreenState();
}

class _ExerciseFormScreenState extends ConsumerState<ExerciseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.exercise?.name);
  late final _description = TextEditingController(
    text: widget.exercise?.description,
  );
  late final _purpose = TextEditingController(text: widget.exercise?.purpose);
  late final _benefits = TextEditingController(text: widget.exercise?.benefits);
  late final _duration = TextEditingController(
    text: '${widget.exercise?.durationMin ?? 15}',
  );
  late final _min = TextEditingController(
    text: '${widget.exercise?.minPlayers ?? 1}',
  );
  late final _max = TextEditingController(
    text: widget.exercise?.maxPlayers?.toString(),
  );
  late final _equipment = TextEditingController(
    text: widget.exercise?.equipment,
  );
  late final _youtube = TextEditingController(
    text: widget.exercise?.youtubeUrl,
  );
  late var _category = widget.exercise?.category ?? ExerciseCategory.technique;
  late var _intensity = widget.exercise?.intensity ?? ExerciseIntensity.medium;
  late var _media = widget.exercise?.mediaType ?? ExerciseMedia.none;
  late final String? _imagePath = widget.exercise?.imagePath;
  Uint8List? _imageBytes;
  String? _imageName;
  var _busy = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _description,
      _purpose,
      _benefits,
      _duration,
      _min,
      _max,
      _equipment,
      _youtube,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    // Resized on the device (also on the web) to keep uploads small.
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _imageBytes = bytes;
      _imageName = file.name;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l = context.l10n;
    if (_media == ExerciseMedia.image &&
        _imageBytes == null &&
        _imagePath == null) {
      context.showSnack(l.imageRequired);
      return;
    }
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final actions = ref.read(planningActionsProvider);
    final ok = await runGuarded(context, () async {
      var path = _imagePath;
      if (_media == ExerciseMedia.image && _imageBytes != null) {
        path = await actions.uploadExerciseImage(
          _imageBytes!,
          _imageName ?? 'image.jpg',
        );
      }
      String? text(TextEditingController c) =>
          c.text.trim().isEmpty ? null : c.text.trim();
      await actions.saveExercise(
        Exercise(
          id: widget.exercise?.id ?? '',
          name: _name.text.trim(),
          category: _category,
          description: _description.text.trim(),
          purpose: _purpose.text.trim(),
          benefits: _benefits.text.trim(),
          durationMin: int.parse(_duration.text),
          minPlayers: int.parse(_min.text),
          maxPlayers: parseIntOrNull(_max.text),
          intensity: _intensity,
          equipment: text(_equipment),
          mediaType: _media,
          youtubeUrl: _media == ExerciseMedia.youtube
              ? (videoUriOf(_youtube.text)?.toString() ?? _youtube.text.trim())
              : null,
          imagePath: _media == ExerciseMedia.image ? path : null,
          archived: widget.exercise?.archived ?? false,
        ),
      );
    }, success: l.saved);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String? required(String? v) =>
        (v ?? '').trim().isEmpty ? l.loginRequiredField : null;
    String? number(String? v, {int min = 1, int max = 180}) {
      final n = int.tryParse(v ?? '');
      return n == null || n < min || n > max ? l.invalidNumber : null;
    }

    final youtubeId = youtubeIdOf(videoUriOf(_youtube.text)?.toString());
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.exercise == null ? l.exerciseNew : l.exerciseEdit),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              key: const Key('exerciseName'),
              controller: _name,
              decoration: InputDecoration(labelText: l.fieldExerciseName),
              validator: required,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ExerciseCategory>(
              initialValue: _category,
              decoration: InputDecoration(labelText: l.fieldCategory),
              items: [
                for (final c in ExerciseCategory.values)
                  DropdownMenuItem(value: c, child: Text(c.label(l))),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              minLines: 2,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: l.fieldDescription,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _purpose,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(labelText: l.fieldPurpose),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _benefits,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(labelText: l.fieldBenefits),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _duration,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(labelText: l.fieldDuration),
                    validator: number,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _min,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(labelText: l.fieldMinPlayers),
                    validator: (v) => number(v, max: 40),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _max,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(labelText: l.fieldMaxPlayers),
                    validator: (v) {
                      if ((v ?? '').trim().isEmpty) return null;
                      final n = int.tryParse(v!);
                      final min = int.tryParse(_min.text) ?? 1;
                      return n == null || n < min || n > 40
                          ? l.invalidNumber
                          : null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(l.fieldIntensity, style: context.text.labelLarge),
            const SizedBox(height: 6),
            SegmentedButton<ExerciseIntensity>(
              showSelectedIcon: false,
              segments: [
                for (final i in ExerciseIntensity.values)
                  ButtonSegment(value: i, label: Text(i.label(l))),
              ],
              selected: {_intensity},
              onSelectionChanged: (s) => setState(() => _intensity = s.first),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _equipment,
              decoration: InputDecoration(labelText: l.fieldEquipment),
            ),
            const SizedBox(height: 16),
            Text(l.fieldMedia, style: context.text.labelLarge),
            const SizedBox(height: 6),
            SegmentedButton<ExerciseMedia>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ExerciseMedia.none,
                  label: Text(l.mediaNone),
                ),
                ButtonSegment(
                  value: ExerciseMedia.youtube,
                  label: Text(l.mediaYoutube),
                ),
                ButtonSegment(
                  value: ExerciseMedia.image,
                  label: Text(l.mediaImage),
                ),
              ],
              selected: {_media},
              onSelectionChanged: (s) => setState(() => _media = s.first),
            ),
            const SizedBox(height: 12),
            if (_media == ExerciseMedia.youtube) ...[
              TextFormField(
                controller: _youtube,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(labelText: l.fieldYoutubeUrl),
                onChanged: (_) => setState(() {}),
                validator: (v) => youtubeIdOf(videoUriOf(v)?.toString()) == null
                    ? l.invalidYoutube
                    : null,
              ),
              if (youtubeId != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Image.network(
                        'https://img.youtube.com/vi/$youtubeId/hqdefault.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
            ],
            if (_media == ExerciseMedia.image) ...[
              if (_imageBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    _imageBytes!,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                )
              else if (_imagePath != null)
                Text(_imagePath.split('/').last, style: context.text.bodySmall),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.image_outlined),
                label: Text(
                  _imageBytes == null && _imagePath == null
                      ? l.pickImage
                      : l.changeImage,
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('exerciseSave'),
              onPressed: _busy ? null : _save,
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
  }
}
