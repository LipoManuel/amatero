import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/router/app_router.dart';
import '../../data/models/models.dart';
import '../../shared/context_ext.dart';
import '../../shared/labels.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/crest.dart';
import '../player/player_providers.dart';

/// The blue player card of the Team screen's card view: the photo over the
/// whole card, shirt number and position top left with the crest, the name,
/// and height,
/// weight, foot, matches, goals and cards in the dark panel below.
///
/// It is drawn at [designSize] and scaled to the width it is given, so it
/// looks the same in every column width.
class SquadPlayerCard extends StatelessWidget {
  const SquadPlayerCard({super.key, required this.member, required this.cards});

  final Member member;
  final ({int yellow, int red}) cards;

  static const designSize = Size(240, 336);

  /// Height / width.
  static const aspectRatio = 336 / 240;

  /// How much of the photo shows over the blue (1 = all of it).
  static const photoOpacity = 0.6;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: member.fullName,
      child: GestureDetector(
        key: Key('playerCard-${member.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push(AppRoutes.player(member.id)),
        child: AspectRatio(
          aspectRatio: 1 / aspectRatio,
          child: FittedBox(
            child: SizedBox.fromSize(
              size: designSize,
              child: _CardBody(member: member, cards: cards),
            ),
          ),
        ),
      ),
    );
  }
}

// ---- Colours of the card ----

// Club blue (AppColors.blue / blueDark) in three shades.
const _blueLight = Color(0xFF2F4BFF);
const _blue = Color(0xFF0020D8);
const _blueDeep = Color(0xFF00137F);
const _panel = Color(0xFF0B1030);
const _panelTop = Color(0xFF151C48);
const _ring = Color(0xFFF2F2F2);
const _ringGap = Color(0xFF2B2B2E);
const _labelBlue = Color(0xFF8FA8FF);

/// Where the dark panel starts, as a share of the height.
const _panelTopShare = 0.6;

class _CardBody extends StatelessWidget {
  const _CardBody({required this.member, required this.cards});

  final Member member;
  final ({int yellow, int red}) cards;

  @override
  Widget build(BuildContext context) {
    const h = 336.0;
    const inner = 8.0; // Width of the white/dark/white frame.
    final l = context.l10n;
    final position = member.position;

    return Stack(
      children: [
        // Frame: white ring, thin dark line, thin white line.
        const Positioned.fill(child: CustomPaint(painter: _FramePainter())),
        Positioned.fill(
          child: ClipPath(
            clipper: const _ShieldClipper(inset: inner),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: _BackgroundPainter()),
                ),
                // Photo over the whole card, a little see-through.
                Positioned.fill(child: _Photo(member: member)),
                const Positioned.fill(
                  child: CustomPaint(painter: _PanelPainter()),
                ),
                // Number, position, crest.
                Positioned(
                  left: 22,
                  top: 26,
                  width: 64,
                  child: Column(
                    children: [
                      FittedBox(
                        child: Text(
                          '${member.shirtNumber ?? ''}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 52,
                            height: 0.95,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1,
                            shadows: [
                              Shadow(color: Colors.black38, blurRadius: 6),
                            ],
                          ),
                        ),
                      ),
                      if (position != null) ...[
                        Text(
                          greekCaps(position.abbreviation(l)),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.only(top: 3),
                          width: 40,
                          height: 1.5,
                          color: Colors.white,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Colors.black26, blurRadius: 6),
                          ],
                        ),
                        child: const Crest(size: 34),
                      ),
                    ],
                  ),
                ),
                // Name.
                Positioned(
                  left: 18,
                  right: 18,
                  top: h * _panelTopShare - 40,
                  height: 32,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        greekCaps(member.fullName),
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          shadows: [
                            Shadow(color: Colors.black54, blurRadius: 8),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Stats.
                Positioned(
                  left: 24,
                  right: 24,
                  top: h * _panelTopShare + 10,
                  height: 84,
                  child: _Stats(member: member, cards: cards),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Photo extends ConsumerWidget {
  const _Photo({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = member.photoPath;
    final url = path == null
        ? null
        : ref.watch(playerPhotoUrlProvider(path)).value;
    // No photo: a silhouette beside the number.
    final fallback = Align(
      alignment: const Alignment(0.45, -0.35),
      child: Icon(
        Icons.person_rounded,
        size: 150,
        color: Colors.white.withValues(alpha: 0.22),
      ),
    );

    Widget image;
    if (url == null) {
      image = fallback;
    } else if (url.startsWith('data:')) {
      // The mock backend hands out data: URIs.
      final Uint8List bytes = UriData.parse(url).contentAsBytes();
      image = Image.memory(
        bytes,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (_, _, _) => fallback,
      );
    } else {
      image = Image.network(
        url,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    if (url == null) return image;
    return Opacity(opacity: SquadPlayerCard.photoOpacity, child: image);
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.member, required this.cards});

  final Member member;
  final ({int yellow, int red}) cards;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final height = member.heightCm;
    final weight = member.weightKg;
    final foot = member.preferredFoot;

    return Row(
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Stat(
                value: height == null
                    ? '–'
                    : l.cardHeightMeters(
                        NumberFormat('0.00', locale).format(height / 100),
                      ),
                label: l.heightLabel,
              ),
              _Stat(
                value: weight == null ? '–' : l.cardWeightKg(weight),
                label: l.weightLabel,
              ),
              _Stat(
                value: foot == null ? '–' : greekCaps(foot.label(l)),
                label: l.preferredFootLabel,
              ),
            ],
          ),
        ),
        Container(
          width: 1,
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          color: Colors.white.withValues(alpha: 0.35),
        ),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Stat(value: '${member.matchesPlayed}', label: l.statMatches),
              _Stat(value: '${member.goals}', label: l.statGoals),
              _Stat(
                label: l.statCards,
                valueWidget: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CardIcon(type: CardType.yellow, height: 12),
                    const SizedBox(width: 3),
                    Text('${cards.yellow}', style: _Stat.valueStyle),
                    const SizedBox(width: 8),
                    const CardIcon(type: CardType.red, height: 12),
                    const SizedBox(width: 3),
                    Text('${cards.red}', style: _Stat.valueStyle),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, this.value, this.valueWidget});

  final String label;
  final String? value;
  final Widget? valueWidget;

  static const valueStyle = TextStyle(
    color: Colors.white,
    fontSize: 15,
    height: 1.05,
    fontWeight: FontWeight.w800,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 16,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: valueWidget ?? Text(value!, style: valueStyle),
          ),
        ),
        SizedBox(
          height: 11,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              greekCaps(label),
              style: const TextStyle(
                color: _labelBlue,
                fontSize: 9.5,
                height: 1.1,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---- Shape and painting ----

/// The card outline in [size], [inset] in from the edge: cut top corners,
/// straight sides, and a curved point at the bottom.
Path shieldPath(Size size, {double inset = 0}) {
  final w = size.width, h = size.height;
  final i = inset;
  final cut = 30 - i * 0.4;
  return Path()
    ..moveTo(i + cut, i)
    ..lineTo(w - i - cut, i)
    ..lineTo(w - i, i + cut)
    ..lineTo(w - i, h * 0.82 - i * 0.3)
    ..cubicTo(w - i, h * 0.89, w * 0.62, h * 0.95 - i * 0.6, w / 2, h - i)
    ..cubicTo(w * 0.38, h * 0.95 - i * 0.6, i, h * 0.89, i, h * 0.82 - i * 0.3)
    ..lineTo(i, i + cut)
    ..close();
}

class _ShieldClipper extends CustomClipper<Path> {
  const _ShieldClipper({required this.inset});

  final double inset;

  @override
  Path getClip(Size size) => shieldPath(size, inset: inset);

  @override
  bool shouldReclip(_ShieldClipper oldClipper) => oldClipper.inset != inset;
}

class _FramePainter extends CustomPainter {
  const _FramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawShadow(shieldPath(size), Colors.black, 6, false);
    canvas.drawPath(shieldPath(size), Paint()..color = _ring);
    canvas.drawPath(shieldPath(size, inset: 4), Paint()..color = _ringGap);
    canvas.drawPath(shieldPath(size, inset: 5.5), Paint()..color = _ring);
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) => false;
}

/// Blue with diagonal stripes and a faint star, under the photo.
class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final panelTop = h * _panelTopShare;

    // Blue, over the whole card.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [_blueLight, _blue, _blueDeep],
          stops: [0, 0.45, 0.8],
        ).createShader(Offset.zero & size),
    );

    // Diagonal stripes.
    final stripe = Paint()..color = Colors.white.withValues(alpha: 0.07);
    for (final x in [w * 0.35, w * 0.62, w * 0.9]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + 26, 0)
          ..lineTo(x + 26 - panelTop * 0.8, panelTop)
          ..lineTo(x - panelTop * 0.8, panelTop)
          ..close(),
        stripe,
      );
    }

    // Faint star behind the photo.
    canvas.drawPath(
      _star(Offset(w * 0.56, h * 0.33), w * 0.34),
      Paint()..color = Colors.white.withValues(alpha: 0.06),
    );
  }

  static Path _star(Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? r : r * 0.42;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final p = c + Offset.fromDirection(angle, radius);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_BackgroundPainter oldDelegate) => false;
}

/// Over the photo: a shade behind the name, the see-through dark panel with
/// a blue line along its edge, and the white and blue stripe above it.
class _PanelPainter extends CustomPainter {
  const _PanelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final panelTop = h * _panelTopShare;

    // Shade so the name reads over any photo.
    final shade = Rect.fromLTWH(0, panelTop - 70, w, 70);
    canvas.drawRect(
      shade,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0x66000000)],
        ).createShader(shade),
    );

    // Dark panel; the photo shows through a little.
    final panel = Rect.fromLTWH(0, panelTop, w, h - panelTop);
    canvas.drawRect(
      panel,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _panelTop.withValues(alpha: 0.82),
            _panel.withValues(alpha: 0.9),
          ],
        ).createShader(panel),
    );

    // Blue line along the panel's edge.
    canvas.save();
    canvas.clipRect(panel);
    canvas.drawPath(
      shieldPath(size, inset: 6),
      Paint()
        ..color = _blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.restore();

    // White and blue stripe under the name.
    canvas.drawRect(
      Rect.fromLTWH(0, panelTop - 6, w, 4),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, panelTop - 2, w, 2.5),
      Paint()..color = _blueLight,
    );
  }

  @override
  bool shouldRepaint(_PanelPainter oldDelegate) => false;
}

/// Upper case without the Greek accents, as Greek capitals are written:
/// "Ύψος" → "ΥΨΟΣ".
String greekCaps(String text) {
  const plain = {
    'Ά': 'Α',
    'Έ': 'Ε',
    'Ή': 'Η',
    'Ί': 'Ι',
    'Ό': 'Ο',
    'Ύ': 'Υ',
    'Ώ': 'Ω',
  };
  final upper = text.toUpperCase();
  final out = StringBuffer();
  for (final rune in upper.runes) {
    final char = String.fromCharCode(rune);
    out.write(plain[char] ?? char);
  }
  // ΐ and ΰ upper-case to several code points with a combining accent.
  return out.toString().replaceAll('́', '');
}
