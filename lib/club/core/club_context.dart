import 'package:material_ui/material_ui.dart';

import 'config/env.dart';

/// The Amatero club the signed-in member belongs to. Set when the member is
/// loaded; the app uses it for the team name, crest initials and venue.
class ClubInfo {
  const ClubInfo({
    required this.id,
    required this.name,
    required this.unionId,
    this.shortName,
    this.homeGround,
    this.colors,
  });

  final String id;
  final String name;
  final String? shortName;
  final String unionId;
  final String? homeGround;

  /// The club's colours as the union wrote them, e.g. «Κόκκινο-μαύρο».
  final String? colors;

  /// Up to three letters for the round badge.
  String get initials => clubInitials(shortName ?? name);
}

/// Fixtures, opponents, scores and tables come from the union in Amatero, so
/// the club app hides the screens that would edit them.
/// The mock data used in debug runs and tests keeps the editing screens.
bool get kOfficialFixtures => Env.hasSupabase;

final currentClub = ValueNotifier<ClubInfo?>(null);

/// Our club's name, or a neutral fallback before it is loaded.
String ourClubName() => currentClub.value?.name ?? 'Σωματείο';

/// The club's home ground, or a generic label.
String ourHomeGround() {
  final ground = currentClub.value?.homeGround?.trim() ?? '';
  return ground.isEmpty ? 'Γήπεδο ομάδας' : ground;
}

String clubInitials(String name) {
  const skip = {'Α.Ο.', 'Α.Σ.', 'Γ.Σ.', 'Π.Α.Ε.', 'Α.Π.Σ.', 'Α.Ε.', 'Π.Σ.'};
  final words = name
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && !skip.contains(w))
      .toList();
  if (words.isEmpty) return name.isEmpty ? '?' : name.characters3;
  if (words.length == 1) return words.first.characters3;
  return words.take(3).map((w) => w.substring(0, 1)).join().toUpperCase();
}

extension on String {
  String get characters3 => (length <= 3 ? this : substring(0, 3)).toUpperCase();
}

/// The app's main and accent colours, taken from the club's colours.
class ClubPalette {
  const ClubPalette(this.primary, this.accent);

  /// Amatero green with a red accent, before a club is loaded.
  static const fallback = ClubPalette(Color(0xFF0B3D2E), Color(0xFFE00000));

  static ClubPalette get current =>
      ClubPalette.fromText(currentClub.value?.colors) ?? fallback;

  final Color primary;
  final Color accent;

  Color get primaryDark => Color.lerp(primary, const Color(0xFF000000), 0.35)!;

  static const _named = <String, Color>{
    'κοκκιν': Color(0xFFC8102E),
    'μπορντ': Color(0xFF7B1E2B),
    'βυσσιν': Color(0xFF7B1E2B),
    'πορτοκαλ': Color(0xFFEF6C00),
    'κιτριν': Color(0xFFF2C200),
    'χρυσ': Color(0xFFC9A227),
    'πρασιν': Color(0xFF1B7F3B),
    'λαχαν': Color(0xFF43A047),
    'γαλαζ': Color(0xFF1E88E5),
    'σιελ': Color(0xFF1E88E5),
    'μπλε': Color(0xFF0033A0),
    'κυαν': Color(0xFF0033A0),
    'μωβ': Color(0xFF5E2B97),
    'ροζ': Color(0xFFD81B60),
    'καφε': Color(0xFF6D4C41),
    'γκρι': Color(0xFF616161),
    'ασημ': Color(0xFF9E9E9E),
    'μαυρ': Color(0xFF111111),
    'λευκ': Color(0xFFFFFFFF),
    'ασπρ': Color(0xFFFFFFFF),
  };

  static String _plain(String s) => s
      .toLowerCase()
      .replaceAll('ά', 'α')
      .replaceAll('έ', 'ε')
      .replaceAll('ή', 'η')
      .replaceAll('ί', 'ι')
      .replaceAll('ό', 'ο')
      .replaceAll('ύ', 'υ')
      .replaceAll('ώ', 'ω');

  static Color? _colour(String word) {
    final w = _plain(word.trim());
    for (final e in _named.entries) {
      if (w.startsWith(e.key) || w.contains(e.key)) return e.value;
    }
    return null;
  }

  static bool _light(Color c) => c.computeLuminance() > 0.35;

  /// «Κόκκινο-μαύρο», «Μπλε/Λευκό», «πράσινο, κίτρινο»… null when no
  /// colour is recognised.
  static ClubPalette? fromText(String? text) {
    if (text == null || text.trim().isEmpty) return null;
    final found = [
      for (final part in text.split(RegExp(r'[-–/,&+]| και ')))
        ?_colour(part),
    ];
    if (found.isEmpty) return null;
    var main = found.first;
    var second = found.length > 1 ? found[1] : null;
    // White text sits on the main colour, so it must be dark enough.
    if (_light(main) && second != null && !_light(second)) {
      (main, second) = (second, main);
    }
    if (_light(main)) main = Color.lerp(main, const Color(0xFF000000), 0.45)!;
    // The accent must show on white cards: white or near-white won't.
    final accent = second == null || second.computeLuminance() > 0.8
        ? main
        : second;
    return ClubPalette(main, accent);
  }
}
