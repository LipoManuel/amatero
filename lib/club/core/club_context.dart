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
    this.appColor,
  });

  final String id;
  final String name;
  final String? shortName;
  final String unionId;
  final String? homeGround;

  /// The club's colours as the union wrote them, e.g. «Κόκκινο-μαύρο».
  final String? colors;

  /// The member's own choice among [ClubPalette.options] (main colour as
  /// RRGGBB), or null for the club's default.
  final String? appColor;

  ClubInfo withAppColor(String? value) => ClubInfo(
    id: id,
    name: name,
    unionId: unionId,
    shortName: shortName,
    homeGround: homeGround,
    colors: colors,
    appColor: value,
  );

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
  String get characters3 =>
      (length <= 3 ? this : substring(0, 3)).toUpperCase();
}

/// The app's main and accent colours, taken from the club's colours.
class ClubPalette {
  const ClubPalette(this.primary, this.accent, {this.name = ''});

  /// Amatero green with a red accent, before a club is loaded.
  static const fallback = ClubPalette(Color(0xFF0B3D2E), Color(0xFFE00000));

  static ClubPalette get current {
    final club = currentClub.value;
    final options = ClubPalette.options(club?.colors);
    if (options.isEmpty) return fallback;
    return options.firstWhere(
      (o) => o.hex == club?.appColor,
      orElse: () => options.first,
    );
  }

  final Color primary;
  final Color accent;

  /// «Κόκκινο», «Σκούρο κόκκινο»… for the colour picker.
  final String name;

  /// The main colour as RRGGBB, as stored in club_members.app_color.
  String get hex => (primary.toARGB32() & 0xFFFFFF)
      .toRadixString(16)
      .padLeft(6, '0')
      .toUpperCase();

  Color get primaryDark => Color.lerp(primary, const Color(0xFF000000), 0.35)!;

  static const _names = <String, String>{
    'κοκκιν': 'Κόκκινο',
    'μπορντ': 'Μπορντό',
    'βυσσιν': 'Βυσσινί',
    'πορτοκαλ': 'Πορτοκαλί',
    'κιτριν': 'Κίτρινο',
    'χρυσ': 'Χρυσό',
    'πρασιν': 'Πράσινο',
    'λαχαν': 'Λαχανί',
    'γαλαζ': 'Γαλάζιο',
    'σιελ': 'Σιέλ',
    'μπλε': 'Μπλε',
    'κυαν': 'Κυανό',
    'μωβ': 'Μωβ',
    'ροζ': 'Ροζ',
    'καφε': 'Καφέ',
    'γκρι': 'Γκρι',
    'ασημ': 'Ασημί',
    'μαυρ': 'Μαύρο',
    'λευκ': 'Λευκό',
    'ασπρ': 'Λευκό',
  };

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

  static String? _key(String word) {
    final w = _plain(word.trim());
    for (final k in _named.keys) {
      if (w.contains(k)) return k;
    }
    return null;
  }

  static Color? _colour(String word) => _named[_key(word)];

  static List<String> _keys(String text) => [
    for (final part in text.split(RegExp(r'[-–/,&+]| και '))) ?_key(part),
  ];

  /// What a member may pick: the club default first, then each kit colour
  /// as the main colour, in its normal and darker shade. Light colours
  /// (white, yellow…) can't carry white text, so they only appear as the
  /// second colour.
  static List<ClubPalette> options(String? text) {
    final base = fromText(text);
    if (base == null) return const [];
    final keys = _keys(text!);
    String nameOf(Color c) {
      for (final k in keys) {
        if (_named[k] == c) return _names[k]!;
      }
      return 'Χρώμα ομάδας';
    }

    final out = <ClubPalette>[
      ClubPalette(base.primary, base.accent, name: nameOf(base.primary)),
    ];
    void add(ClubPalette p) {
      if (out.every((o) => o.hex != p.hex)) out.add(p);
    }

    for (final k in keys) {
      final c = _named[k]!;
      if (_light(c)) continue;
      final others = [
        for (final o in keys)
          if (o != k && _named[o]!.computeLuminance() <= 0.8) _named[o]!,
      ];
      final accent = others.isEmpty ? c : others.first;
      add(ClubPalette(c, accent, name: _names[k]!));
      if (k != 'μαυρ') {
        add(
          ClubPalette(
            Color.lerp(c, const Color(0xFF000000), 0.35)!,
            accent,
            name: 'Σκούρο ${_names[k]!.toLowerCase()}',
          ),
        );
      }
    }
    return out;
  }

  static bool _light(Color c) => c.computeLuminance() > 0.35;

  /// «Κόκκινο-μαύρο», «Μπλε/Λευκό», «πράσινο, κίτρινο»… null when no
  /// colour is recognised.
  static ClubPalette? fromText(String? text) {
    if (text == null || text.trim().isEmpty) return null;
    final found = [
      for (final part in text.split(RegExp(r'[-–/,&+]| και '))) ?_colour(part),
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
