import 'member.dart';

/// A member's matches, goals, assists and cards in one season
/// (member_season_stats view, migration 0008).
class PlayerSeasonStats {
  const PlayerSeasonStats({
    required this.season,
    this.matchesPlayed = 0,
    this.goals = 0,
    this.assists = 0,
    this.yellowCards = 0,
    this.redCards = 0,
  });

  /// "2026-27", see seasonOf().
  final String season;
  final int matchesPlayed;
  final int goals;
  final int assists;
  final int yellowCards;
  final int redCards;

  int get goalContributions => goals + assists;

  double get goalsPerMatch => matchesPlayed == 0 ? 0 : goals / matchesPlayed;

  /// Every season added together. [season] is empty.
  static PlayerSeasonStats total(Iterable<PlayerSeasonStats> seasons) {
    var m = 0, g = 0, a = 0, y = 0, r = 0;
    for (final s in seasons) {
      m += s.matchesPlayed;
      g += s.goals;
      a += s.assists;
      y += s.yellowCards;
      r += s.redCards;
    }
    return PlayerSeasonStats(
      season: '',
      matchesPlayed: m,
      goals: g,
      assists: a,
      yellowCards: y,
      redCards: r,
    );
  }

  /// The row for [season], or zeros.
  static PlayerSeasonStats of(
    Iterable<PlayerSeasonStats> seasons,
    String season,
  ) {
    for (final s in seasons) {
      if (s.season == season) return s;
    }
    return PlayerSeasonStats(season: season);
  }
}

/// The player-profile fields of a member. Every field is written, so null
/// clears it.
///
/// [joinedOn] and the positions are club fields: only a coach (for players)
/// or an admin sets them. Leave [includeClubFields] false otherwise.
class PlayerProfileInput {
  const PlayerProfileInput({
    this.heightCm,
    this.weightKg,
    this.preferredFoot,
    this.joinedOn,
    this.favouritePositions = const [],
    this.alternativePositions = const [],
    this.includeClubFields = false,
  });

  final int? heightCm;
  final int? weightKg;
  final PreferredFoot? preferredFoot;
  final DateTime? joinedOn;
  final List<Position> favouritePositions;
  final List<Position> alternativePositions;
  final bool includeClubFields;

  static const minHeight = 120, maxHeight = 230;
  static const minWeight = 35, maxWeight = 160;

  Map<String, Object?> toJson() => {
    'height_cm': heightCm,
    'weight_kg': weightKg,
    'preferred_foot': preferredFoot?.dbValue,
    if (includeClubFields) ...{
      'joined_on': joinedOn == null ? null : _date(joinedOn!),
      'favourite_positions': [for (final p in favouritePositions) p.dbValue],
      'alternative_positions': [
        for (final p in alternativePositions) p.dbValue,
      ],
    },
  };

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
