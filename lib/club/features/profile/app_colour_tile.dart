import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/club_context.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/repository_providers.dart';
import '../../shared/context_ext.dart';

/// «Χρώμα εφαρμογής»: the member picks the app's colour among the club's
/// kit colours. The default is the club's own colour.
class AppColourTile extends ConsumerWidget {
  const AppColourTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ValueListenableBuilder<ClubInfo?>(
      valueListenable: currentClub,
      builder: (context, club, _) {
        final options = ClubPalette.options(club?.colors);
        final current = ClubPalette.current;
        return ListTile(
          key: const Key('appColourEntry'),
          leading: JerseyIcon(palette: current, size: 26),
          title: const Text('Χρώμα εφαρμογής'),
          subtitle: Text(
            options.isEmpty
                ? 'Η ΕΠΣ δεν έχει δηλώσει χρώματα για το σωματείο'
                : current.name,
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: options.length < 2
              ? null
              : () => _pick(context, ref, options, current),
        );
      },
    );
  }

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    List<ClubPalette> options,
    ClubPalette current,
  ) async {
    final chosen = await showModalBottomSheet<ClubPalette>(
      context: context,
      showDragHandle: true,
      useRootNavigator: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Χρώμα εφαρμογής',
                style: context.text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Διάλεξε ένα από τα χρώματα της ομάδας σου.',
                style: context.text.bodySmall?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final (i, o) in options.indexed)
                    _Swatch(
                      palette: o,
                      label: i == 0 ? '${o.name} (ομάδας)' : o.name,
                      selected: o.hex == current.hex,
                      onTap: () => Navigator.of(context).pop(o),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || chosen.hex == current.hex) return;
    final isDefault = chosen.hex == options.first.hex;
    try {
      await ref
          .read(dataBackendProvider)
          .setMyAppColor(isDefault ? null : chosen.hex);
    } catch (e) {
      if (context.mounted) context.showSnack('$e');
    }
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.palette,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ClubPalette palette;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? palette.primary : AppColors.border,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: Column(
          children: [
            JerseyIcon(palette: palette, size: 44),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: context.text.labelMedium?.copyWith(
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A football shirt in the palette's colours: main colour body, second
/// colour on the collar and sleeve cuffs.
class JerseyIcon extends StatelessWidget {
  const JerseyIcon({super.key, required this.palette, this.size = 24});

  final ClubPalette palette;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _JerseyPainter(palette)),
  );
}

class _JerseyPainter extends CustomPainter {
  _JerseyPainter(this.palette);

  final ClubPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final body = Path()
      ..moveTo(w * 0.34, h * 0.08)
      ..lineTo(w * 0.08, h * 0.2)
      ..lineTo(w * 0.0, h * 0.46)
      ..lineTo(w * 0.18, h * 0.52)
      ..lineTo(w * 0.22, h * 0.42)
      ..lineTo(w * 0.22, h * 0.95)
      ..lineTo(w * 0.78, h * 0.95)
      ..lineTo(w * 0.78, h * 0.42)
      ..lineTo(w * 0.82, h * 0.52)
      ..lineTo(w * 1.0, h * 0.46)
      ..lineTo(w * 0.92, h * 0.2)
      ..lineTo(w * 0.66, h * 0.08)
      ..quadraticBezierTo(w * 0.5, h * 0.22, w * 0.34, h * 0.08)
      ..close();
    canvas.drawPath(body, Paint()..color = palette.primary);
    final trim = Paint()
      ..color = palette.accent == palette.primary
          ? AppColors.white
          : palette.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.06
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.34, h * 0.08)
        ..quadraticBezierTo(w * 0.5, h * 0.22, w * 0.66, h * 0.08),
      trim,
    );
    canvas.drawLine(
      Offset(w * 0.03, h * 0.43),
      Offset(w * 0.17, h * 0.48),
      trim,
    );
    canvas.drawLine(
      Offset(w * 0.97, h * 0.43),
      Offset(w * 0.83, h * 0.48),
      trim,
    );
    canvas.drawPath(
      body,
      Paint()
        ..color = const Color(0x33000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_JerseyPainter old) =>
      old.palette.primary != palette.primary ||
      old.palette.accent != palette.accent;
}
