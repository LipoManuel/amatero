import 'package:flutter/foundation.dart';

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
  });

  final String id;
  final String name;
  final String? shortName;
  final String unionId;
  final String? homeGround;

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
