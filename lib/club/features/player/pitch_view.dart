import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';

/// Where each pitch position sits, as fractions of the pitch (our goal at
/// the bottom). Full backs and wingers play on both sides.
const _spots = <Position, List<Offset>>{
  Position.striker: [Offset(0.5, 0.15)],
  Position.winger: [Offset(0.17, 0.27), Offset(0.83, 0.27)],
  Position.attackingMidfielder: [Offset(0.5, 0.36)],
  Position.centralMidfielder: [Offset(0.5, 0.49)],
  Position.defensiveMidfielder: [Offset(0.5, 0.61)],
  Position.fullBack: [Offset(0.17, 0.71), Offset(0.83, 0.71)],
  Position.centreBack: [Offset(0.5, 0.76)],
  Position.goalkeeper: [Offset(0.5, 0.92)],
};

enum PositionRole { favourite, alternative, none }

/// A football pitch with every position on it: favourites in red,
/// alternatives in white with a blue border, the rest faded.
///
/// With [onTap] the badges become buttons (for editing).
class PitchView extends StatelessWidget {
  const PitchView({
    super.key,
    required this.favourites,
    required this.alternatives,
    this.onTap,
  });

  final List<Position> favourites;
  final List<Position> alternatives;
  final ValueChanged<Position>? onTap;

  PositionRole _roleOf(Position p) {
    if (favourites.any((f) => f.pitchSpot == p)) return PositionRole.favourite;
    if (alternatives.any((a) => a.pitchSpot == p)) {
      return PositionRole.alternative;
    }
    return PositionRole.none;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final badgeW = (w * 0.19).clamp(34.0, 52.0);
          final badgeH = badgeW * 0.64;
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                const Positioned.fill(child: CustomPaint(painter: _Pitch())),
                for (final entry in _spots.entries)
                  for (final (i, spot) in entry.value.indexed)
                    Positioned(
                      left: spot.dx * w - badgeW / 2,
                      top: spot.dy * h - badgeH / 2,
                      width: badgeW,
                      height: badgeH,
                      child: _PitchBadge(
                        label: entry.key.abbreviation(l),
                        role: _roleOf(entry.key),
                        semanticsLabel: entry.key.label(l),
                        // One button per position, even when it is shown
                        // on both sides.
                        excludeSemantics: i > 0,
                        onTap: onTap == null ? null : () => onTap!(entry.key),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PitchBadge extends StatelessWidget {
  const _PitchBadge({
    required this.label,
    required this.role,
    required this.semanticsLabel,
    required this.excludeSemantics,
    this.onTap,
  });

  final String label;
  final PositionRole role;
  final String semanticsLabel;
  final bool excludeSemantics;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (fill, border, ink) = switch (role) {
      PositionRole.favourite => (
        AppColors.red,
        AppColors.white,
        AppColors.white,
      ),
      PositionRole.alternative => (
        AppColors.white,
        AppColors.blue,
        AppColors.blueDark,
      ),
      PositionRole.none => (
        Colors.black.withValues(alpha: 0.22),
        Colors.white.withValues(alpha: 0.35),
        Colors.white.withValues(alpha: 0.7),
      ),
    };
    final state = switch (role) {
      PositionRole.favourite => l.positionStateFavourite,
      PositionRole.alternative => l.positionStateAlternative,
      PositionRole.none => l.positionStateNone,
    };
    final badge = Container(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: border, width: 2),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            label,
            style: TextStyle(
              color: ink,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
    if (excludeSemantics) {
      return ExcludeSemantics(
        child: onTap == null
            ? badge
            : GestureDetector(onTap: onTap, child: badge),
      );
    }
    return Semantics(
      label: '$semanticsLabel: $state',
      button: onTap != null,
      excludeSemantics: true,
      child: onTap == null
          ? badge
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(7),
              child: badge,
            ),
    );
  }
}

class _Pitch extends CustomPainter {
  const _Pitch();

  static const _grass = Color(0xFF1F7A43);
  static const _stripe = Color(0xFF238A4B);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = _grass);
    final stripe = Paint()..color = _stripe;
    for (var i = 0; i < 12; i += 2) {
      canvas.drawRect(Rect.fromLTWH(0, h * i / 12, w, h / 12), stripe);
    }
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final m = w * 0.035;
    canvas.drawRect(Rect.fromLTRB(m, m, w - m, h - m), line);
    canvas.drawLine(Offset(m, h / 2), Offset(w - m, h / 2), line);
    canvas.drawCircle(Offset(w / 2, h / 2), w * 0.13, line);
    // Penalty and goal areas, top and bottom.
    for (final top in [true, false]) {
      final boxW = w * 0.5, boxH = h * 0.14;
      final smallW = w * 0.24, smallH = h * 0.05;
      final y = top ? m : h - m;
      final dir = top ? 1.0 : -1.0;
      canvas.drawRect(
        Rect.fromPoints(
          Offset((w - boxW) / 2, y),
          Offset((w + boxW) / 2, y + dir * boxH),
        ),
        line,
      );
      canvas.drawRect(
        Rect.fromPoints(
          Offset((w - smallW) / 2, y),
          Offset((w + smallW) / 2, y + dir * smallH),
        ),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_Pitch oldDelegate) => false;
}

/// Small badge for legends next to the pitch.
class PositionBadge extends StatelessWidget {
  const PositionBadge({super.key, required this.position, required this.role});

  final Position position;
  final PositionRole role;

  @override
  Widget build(BuildContext context) {
    final favourite = role == PositionRole.favourite;
    return Container(
      width: 34,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: favourite ? AppColors.red : AppColors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: favourite ? AppColors.red : AppColors.blue,
          width: 2,
        ),
      ),
      child: Text(
        position.abbreviation(context.l10n),
        style: TextStyle(
          color: favourite ? AppColors.white : AppColors.blueDark,
          fontWeight: FontWeight.w800,
          fontSize: 11,
        ),
      ),
    );
  }
}

/// "Αγαπημένες θέσεις" and "Εναλλακτικές θέσεις" lists.
class PositionsLegend extends StatelessWidget {
  const PositionsLegend({
    super.key,
    required this.favourites,
    required this.alternatives,
  });

  final List<Position> favourites;
  final List<Position> alternatives;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget section(String title, List<Position> list, PositionRole role) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: context.text.labelMedium?.copyWith(
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            if (list.isEmpty)
              Text(
                l.noPositionsSet,
                style: context.text.bodyMedium?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            for (final p in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    PositionBadge(position: p, role: role),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        p.pitchSpot.label(l),
                        style: context.text.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        section(l.favouritePositions, favourites, PositionRole.favourite),
        const SizedBox(height: 14),
        section(l.alternativePositions, alternatives, PositionRole.alternative),
      ],
    );
  }
}
