import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/crest.dart';
import 'player_providers.dart';

/// The player's photo as a card: shirt number top left, crest top right.
/// Without a photo (or while it loads) a silhouette in the club's kit.
class PlayerPhoto extends ConsumerWidget {
  const PlayerPhoto({
    super.key,
    required this.member,
    this.width = 120,
    this.compact = false,
  });

  final Member member;
  final double width;

  /// Small card for the lineup pitch: thinner border, bigger number, no
  /// crest.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = member.photoPath;
    final url = path == null
        ? null
        : ref.watch(playerPhotoUrlProvider(path)).value;
    const silhouette = CustomPaint(painter: _Silhouette());
    final number = member.shirtNumber;

    return Container(
      width: width,
      height: width * 4 / 3,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(compact ? 10 : 16),
        border: Border.all(color: AppColors.white, width: compact ? 2 : 3),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE9EDFF), Color(0xFFB9C4FF)],
        ),
        boxShadow: [
          compact
              ? const BoxShadow(
                  color: Color(0x59000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                )
              : const BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(compact ? 8 : 13),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url == null) silhouette else _image(url, silhouette),
            if (number != null)
              Positioned(
                left: compact ? width * 0.07 : 8,
                top: compact ? 0 : 4,
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: width * (compact ? 0.34 : 0.26),
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    color: url == null ? AppColors.blueDark : AppColors.white,
                    shadows: url == null
                        ? null
                        : const [Shadow(color: Colors.black54, blurRadius: 6)],
                  ),
                ),
              ),
            if (!compact)
              Positioned(right: 6, top: 6, child: Crest(size: width * 0.2)),
          ],
        ),
      ),
    );
  }

  Widget _image(String url, Widget fallback) {
    // The mock backend hands out data: URIs.
    if (url.startsWith('data:')) {
      final Uint8List bytes = UriData.parse(url).contentAsBytes();
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

/// Head and shoulders in the blue shirt with the red star.
class _Silhouette extends CustomPainter {
  const _Silhouette();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.36),
      w * 0.2,
      Paint()..color = const Color(0xFF5A6AA8),
    );
    final body = Path()
      ..moveTo(w * 0.08, h)
      ..cubicTo(w * 0.1, h * 0.7, w * 0.27, h * 0.62, w * 0.5, h * 0.62)
      ..cubicTo(w * 0.73, h * 0.62, w * 0.9, h * 0.7, w * 0.92, h)
      ..close();
    canvas.drawPath(body, Paint()..color = AppColors.blue);
    final collar = Path()
      ..moveTo(w * 0.4, h * 0.63)
      ..lineTo(w * 0.5, h * 0.71)
      ..lineTo(w * 0.6, h * 0.63);
    canvas.drawPath(
      collar,
      Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.03,
    );
    canvas.drawPath(
      _star(Offset(w * 0.7, h * 0.82), w * 0.07),
      Paint()..color = AppColors.red,
    );
  }

  static Path _star(Offset c, double r) {
    const points = 5;
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final radius = i.isEven ? r : r * 0.45;
      final angle = -1.5708 + i * 3.14159 / points;
      final p = c + Offset.fromDirection(angle, radius);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_Silhouette oldDelegate) => false;
}
