import 'package:material_ui/material_ui.dart';

import '../../core/club_context.dart';
import '../../core/theme/app_colors.dart';

/// Our club's badge: the club's initials in a blue ring (Amatero has no
/// crest images yet).
class Crest extends StatelessWidget {
  const Crest({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ClubInfo?>(
      valueListenable: currentClub,
      builder: (context, club, _) {
        final text = club?.initials ?? '';
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.blue, width: size * 0.08),
          ),
          alignment: Alignment.center,
          child: text.isEmpty
              ? Icon(Icons.shield_rounded, color: AppColors.blue, size: size * 0.55)
              : FittedBox(
                  child: Padding(
                    padding: EdgeInsets.all(size * 0.14),
                    child: Text(
                      text,
                      style: TextStyle(
                        color: AppColors.blue,
                        fontWeight: FontWeight.w900,
                        fontSize: size * 0.36,
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}

/// A neutral round badge with the opponent's initial.
class OpponentCrest extends StatelessWidget {
  const OpponentCrest({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  String get _initial {
    final clean = name.replaceAll(RegExp(r'[\[\]]'), '').trim();
    if (clean.isEmpty) return '?';
    return clean.split(' ').last[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.background,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border, width: size * 0.06),
      ),
      alignment: Alignment.center,
      child: Text(
        _initial,
        style: TextStyle(
          color: AppColors.muted,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.42,
        ),
      ),
    );
  }
}

/// A team's badge from its uploaded image ([url]): a white circle with the
/// whole logo inside, so square and tall logos aren't cut. Falls back to
/// [OpponentCrest] while there is no image or it can't be loaded.
class TeamCrestImage extends StatelessWidget {
  const TeamCrestImage({
    super.key,
    required this.url,
    required this.name,
    this.size = 40,
  });

  final String url;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    Widget fallback(BuildContext _, Object _, StackTrace? _) =>
        OpponentCrest(name: name, size: size);

    // The mock backend keeps uploads in data: URLs.
    final data = url.startsWith('data:') ? Uri.tryParse(url)?.data : null;
    final image = data != null
        ? Image.memory(
            data.contentAsBytes(),
            fit: BoxFit.contain,
            errorBuilder: fallback,
          )
        : Image.network(
            url,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            cacheWidth: (size * 3).round(),
            errorBuilder: fallback,
          );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border, width: size * 0.04),
      ),
      padding: EdgeInsets.all(size * 0.1),
      child: ClipOval(child: image),
    );
  }
}
