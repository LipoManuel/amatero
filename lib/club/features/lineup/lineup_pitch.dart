import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../player/player_photo.dart';

/// Maps lineup coordinates (0..1, see [LineupSpot]) to the pitch drawn in
/// perspective: the far half is narrower than the near one.
class PitchGeometry {
  const PitchGeometry(this.size);

  final Size size;

  static const _pad = .05;
  static const _farWidth = .7;
  static const _spread = .9;

  double _k(double y) => _farWidth + (1 - _farWidth) * y;

  Offset toScreen(double x, double y) => Offset(
    size.width / 2 + (x - .5) * size.width * _spread * _k(y),
    size.height * _pad + y * size.height * (1 - 2 * _pad),
  );

  /// The lineup coordinates of a point on the pitch, kept inside it.
  (double, double) toPitch(Offset p) {
    final y = ((p.dy - size.height * _pad) / (size.height * (1 - 2 * _pad)))
        .clamp(.04, .96)
        .toDouble();
    final x = ((p.dx - size.width / 2) / (size.width * _spread * _k(y)) + .5)
        .clamp(.03, .97)
        .toDouble();
    return (x, y);
  }

  /// Width of a player card at depth [y]: further away is smaller.
  double cardWidth(double y) =>
      (size.width * .088).clamp(40.0, 84.0) * (.84 + .16 * y);
}

/// The green pitch with its lines, in perspective.
class PitchPainter extends CustomPainter {
  const PitchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final g = PitchGeometry(size);
    Offset p(double x, double y) => g.toScreen(x, y);
    Path quad(double x0, double y0, double x1, double y1) => Path()
      ..moveTo(p(x0, y0).dx, p(x0, y0).dy)
      ..lineTo(p(x1, y0).dx, p(x1, y0).dy)
      ..lineTo(p(x1, y1).dx, p(x1, y1).dy)
      ..lineTo(p(x0, y1).dx, p(x0, y1).dy)
      ..close();

    canvas.drawPath(quad(0, 0, 1, 1), Paint()..color = const Color(0xFF1D7A43));
    final stripe = Paint()..color = const Color(0x0BFFFFFF);
    for (var i = 1; i < 10; i += 2) {
      canvas.drawPath(quad(0, i / 10, 1, (i + 1) / 10), stripe);
    }

    final line = Paint()
      ..color = const Color(0xB3FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas
      ..drawPath(quad(0, 0, 1, 1), line)
      ..drawLine(p(0, .5), p(1, .5), line)
      ..drawPath(quad(.2, .83, .8, 1), line)
      ..drawPath(quad(.36, .94, .64, 1), line)
      ..drawPath(quad(.2, 0, .8, .17), line)
      ..drawPath(quad(.36, 0, .64, .06), line);

    Path curve(int steps, Offset Function(double t) at) {
      final path = Path();
      for (var i = 0; i <= steps; i++) {
        final o = at(i / steps);
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      return path;
    }

    canvas
      ..drawPath(
        curve(
          48,
          (t) => p(
            .5 + math.cos(t * 2 * math.pi) * .14,
            .5 + math.sin(t * 2 * math.pi) * .105,
          ),
        ),
        line,
      )
      ..drawPath(
        curve(
          24,
          (t) => p(
            .5 + math.cos(math.pi + t * math.pi) * .1,
            .83 + math.sin(math.pi + t * math.pi) * .045,
          ),
        ),
        line,
      )
      ..drawPath(
        curve(
          24,
          (t) => p(
            .5 + math.cos(math.pi + t * math.pi) * .1,
            .17 - math.sin(math.pi + t * math.pi) * .045,
          ),
        ),
        line,
      );
  }

  @override
  bool shouldRepaint(PitchPainter oldDelegate) => false;
}

/// The dark-blue panel the pitch sits on, with the crest's star behind it.
class PitchPanel extends StatelessWidget {
  const PitchPanel({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;

  /// Right of the title, e.g. [PitchSummary].
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const RadialGradient(
          center: Alignment(.6, -1),
          radius: 1.4,
          colors: [Color(0xFF1430D8), Color(0xFF0A1A8A), Color(0xFF050C45)],
          stops: [0, .4, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -50,
            child: Icon(
              Icons.star_rounded,
              size: 320,
              color: AppColors.white.withValues(alpha: .07),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      greekUpperCase(title),
                      style: context.text.headlineSmall?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    ?trailing,
                  ],
                ),
                const SizedBox(height: 6),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Upper case without the accents, as Greek capitals are written.
String greekUpperCase(String s) {
  const plain = {
    'Ά': 'Α',
    'Έ': 'Ε',
    'Ή': 'Η',
    'Ί': 'Ι',
    'Ό': 'Ο',
    'Ύ': 'Υ',
    'Ώ': 'Ω',
    'Ϊ́': 'Ϊ',
    'Ϋ́': 'Ϋ',
  };
  var upper = s.toUpperCase();
  plain.forEach((from, to) => upper = upper.replaceAll(from, to));
  return upper;
}

Color fitColor(PositionFit fit) => switch (fit) {
  PositionFit.favourite => const Color(0xFF19A35B),
  PositionFit.alternative => const Color(0xFFF29A00),
  PositionFit.other => AppColors.red,
};

String fitLabel(PositionFit fit, BuildContext context) => switch (fit) {
  PositionFit.favourite => context.l10n.lineupFitFavourite,
  PositionFit.alternative => context.l10n.lineupFitAlternative,
  PositionFit.other => context.l10n.lineupFitOther,
};

/// A player on the lineup: photo card, surname, and the position label.
class LineupCard extends StatelessWidget {
  const LineupCard({
    super.key,
    required this.member,
    required this.width,
    this.slot,
    this.showFit = false,
    this.highlight = false,
    this.selected = false,
    this.dropHover = false,
    this.dark = true,
  });

  final Member member;
  final double width;

  /// Position label under the card. Null: the member's favourite position.
  final Position? slot;

  /// Coloured dot: does [slot] suit the player?
  final bool showFit;

  /// The signed-in player: name on yellow.
  final bool highlight;
  final bool selected;

  /// Something is being dragged over this card.
  final bool dropHover;

  /// On the dark pitch (true) or on a light card (false).
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final label = slot ?? member.shownFavouritePositions.firstOrNull;
    final fit = slot == null ? null : positionFit(member, slot!);
    final surname = member.fullName.split(' ').where((s) => s.isNotEmpty);
    final name = surname.isEmpty ? '' : surname.last;
    final goalkeeper = label == Position.goalkeeper;

    return Semantics(
      label: [
        if (member.shirtNumber != null) '${member.shirtNumber}',
        member.fullName,
        if (label != null) label.label(l),
        if (showFit && fit != null) fitLabel(fit, context),
      ].join(', '),
      excludeSemantics: true,
      child: SizedBox(
        width: width * 1.5,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected
                      ? AppColors.yellowCard
                      : dropHover
                      ? AppColors.white
                      : Colors.transparent,
                  width: 3,
                ),
              ),
              padding: const EdgeInsets.all(1),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  PlayerPhoto(member: member, width: width, compact: true),
                  if (showFit && fit != null)
                    Positioned(
                      right: width * .07,
                      top: width * .07,
                      child: Container(
                        width: width * .17,
                        height: width * .17,
                        decoration: BoxDecoration(
                          color: fitColor(fit),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.white, width: 2),
                        ),
                      ),
                    ),
                  if (member.tags.contains(MemberTag.captain))
                    Positioned(
                      right: width * .06,
                      bottom: width * .06,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          l.lineupCaptainAbbr,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Container(
              constraints: BoxConstraints(maxWidth: width * 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: highlight
                    ? AppColors.yellowCard
                    : dark
                    ? AppColors.white
                    : AppColors.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: width < 56 ? 10.5 : 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.blueDark,
                ),
              ),
            ),
            if (label != null) ...[
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: goalkeeper
                      ? AppColors.yellowCard
                      : dark
                      ? const Color(0xD9000A3C)
                      : const Color(0xFFE8ECF7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  label.abbreviation(l),
                  style: TextStyle(
                    fontSize: width < 56 ? 9.5 : 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .5,
                    color: goalkeeper || !dark
                        ? AppColors.blueDark
                        : AppColors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// An empty place of the formation: dashed outline with the position.
class EmptySpotMarker extends StatelessWidget {
  const EmptySpotMarker({
    super.key,
    required this.slot,
    required this.width,
    this.hover = false,
  });

  final Position slot;
  final double width;
  final bool hover;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width * 1.5,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: width,
            height: width * 4 / 3,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: hover ? .3 : .1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.white.withValues(alpha: .7),
                width: 2,
              ),
            ),
            child: Icon(
              Icons.add_rounded,
              color: AppColors.white.withValues(alpha: .8),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            slot.abbreviation(context.l10n),
            style: const TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// Players on the pitch and the formation, e.g. "11/11 · 4-3-1-2".
class PitchSummary extends StatelessWidget {
  const PitchSummary({super.key, required this.formation, required this.count});

  final String formation;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Text(
      [
        context.l10n.lineupOnPitch(count),
        if (formation.isNotEmpty) formation,
      ].join('  ·  '),
      style: context.text.titleLarge?.copyWith(
        color: AppColors.white,
        fontWeight: FontWeight.w900,
        letterSpacing: .5,
      ),
    );
  }
}
