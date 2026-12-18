enum PermissionLevel {
  admin,
  coach,
  captain,
  player,
  staff,

  /// Θεατής: a read-only demo account. Sees everything the admin sees but
  /// can't change anything (the database refuses it, migration 0015). Only
  /// the admin can see or assign it.
  spectator,
}

/// The four lines the Team screen groups players by.
enum PositionGroup { goalkeepers, defenders, midfielders, forwards }

/// Playing position. [dbValue] is what profiles.position stores
/// (see supabase/migrations/0004_positions.sql).
enum Position {
  goalkeeper('goalkeeper', PositionGroup.goalkeepers),
  defender('defender', PositionGroup.defenders),
  centreBack('centre_back', PositionGroup.defenders),
  fullBack('full_back', PositionGroup.defenders),
  midfielder('midfielder', PositionGroup.midfielders),
  defensiveMidfielder('defensive_midfielder', PositionGroup.midfielders),
  centralMidfielder('central_midfielder', PositionGroup.midfielders),
  attackingMidfielder('attacking_midfielder', PositionGroup.midfielders),
  forward('forward', PositionGroup.forwards),
  winger('winger', PositionGroup.forwards),
  striker('striker', PositionGroup.forwards);

  const Position(this.dbValue, this.group);

  final String dbValue;
  final PositionGroup group;

  static Position? fromDb(String? value) {
    for (final p in values) {
      if (p.dbValue == value) return p;
    }
    return null;
  }

  /// The positions that have their own place on the pitch map. The general
  /// ones (defender, midfielder, forward) are shown at [pitchSpot].
  static const pitchPositions = [
    goalkeeper,
    centreBack,
    fullBack,
    defensiveMidfielder,
    centralMidfielder,
    attackingMidfielder,
    winger,
    striker,
  ];

  /// Where this position sits on the pitch map.
  Position get pitchSpot => switch (this) {
    defender => centreBack,
    midfielder => centralMidfielder,
    forward => striker,
    _ => this,
  };
}

/// The foot a player prefers. [dbValue] is what profiles.preferred_foot
/// stores (see supabase/migrations/0008_player_profile.sql).
enum PreferredFoot {
  right('right'),
  left('left'),
  both('both');

  const PreferredFoot(this.dbValue);

  final String dbValue;

  static PreferredFoot? fromDb(String? value) {
    for (final f in values) {
      if (f.dbValue == value) return f;
    }
    return null;
  }
}

enum MemberTag { captain, injured, suspended }

class Member {
  const Member({
    required this.id,
    required this.fullName,
    required this.title,
    required this.permissionLevel,
    this.shirtNumber,
    this.position,
    this.phone,
    this.email,
    this.tags = const {},
    this.matchesPlayed = 0,
    this.goals = 0,
    this.assists = 0,
    this.active = true,
    this.mustChangePassword = false,
    this.heightCm,
    this.weightKg,
    this.preferredFoot,
    this.joinedOn,
    this.favouritePositions = const [],
    this.alternativePositions = const [],
    this.photoPath,
  });

  final String id;
  final String fullName;

  /// Club role shown to people, e.g. "Πρόεδρος" or "Αρχηγός".
  final String title;
  final PermissionLevel permissionLevel;
  final int? shirtNumber;
  final Position? position;
  final String? phone;
  final String? email;
  final Set<MemberTag> tags;
  final int matchesPlayed;
  final int goals;
  final int assists;

  /// Deactivated members can't log in and are hidden from the team.
  final bool active;

  /// Created with a temporary password: must choose their own first.
  final bool mustChangePassword;

  // ---- Player profile (migration 0008) ----
  final int? heightCm;
  final int? weightKg;
  final PreferredFoot? preferredFoot;

  /// When the member joined the club (date only).
  final DateTime? joinedOn;

  /// Positions from [Position.pitchPositions].
  final List<Position> favouritePositions;
  final List<Position> alternativePositions;

  /// Storage path of the photo in the player-photos bucket.
  final String? photoPath;

  /// Favourite positions for the pitch map: the chosen ones, or else the
  /// main [position].
  List<Position> get shownFavouritePositions => favouritePositions.isNotEmpty
      ? favouritePositions
      : [if (position != null) position!.pitchSpot];

  bool get isInjured => tags.contains(MemberTag.injured);

  /// Players have a shirt number. Everyone else is management or staff.
  bool get isPlayer => shirtNumber != null;

  String get firstName => fullName.split(' ').first;

  String get initials => fullName
      .split(' ')
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0])
      .join()
      .toUpperCase();

  Member copyWith({
    PermissionLevel? permissionLevel,
    String? title,
    bool? active,
    bool? mustChangePassword,
  }) => copyWithProfile(
    permissionLevel: permissionLevel,
    title: title,
    active: active,
    mustChangePassword: mustChangePassword,
  );

  /// Like [copyWith], plus the player-profile fields. Nullable profile fields
  /// are passed as functions so they can also be cleared: `heightCm: () =>
  /// null`.
  Member copyWithProfile({
    String? fullName,
    PermissionLevel? permissionLevel,
    String? title,
    int? Function()? shirtNumber,
    Position? Function()? position,
    String? Function()? phone,
    String? Function()? email,
    Set<MemberTag>? tags,
    bool? active,
    bool? mustChangePassword,
    int? Function()? heightCm,
    int? Function()? weightKg,
    PreferredFoot? Function()? preferredFoot,
    DateTime? Function()? joinedOn,
    List<Position>? favouritePositions,
    List<Position>? alternativePositions,
    String? Function()? photoPath,
  }) => Member(
    id: id,
    fullName: fullName ?? this.fullName,
    title: title ?? this.title,
    permissionLevel: permissionLevel ?? this.permissionLevel,
    shirtNumber: shirtNumber != null ? shirtNumber() : this.shirtNumber,
    position: position != null ? position() : this.position,
    phone: phone != null ? phone() : this.phone,
    email: email != null ? email() : this.email,
    tags: tags ?? this.tags,
    matchesPlayed: matchesPlayed,
    goals: goals,
    assists: assists,
    active: active ?? this.active,
    mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    heightCm: heightCm != null ? heightCm() : this.heightCm,
    weightKg: weightKg != null ? weightKg() : this.weightKg,
    preferredFoot: preferredFoot != null ? preferredFoot() : this.preferredFoot,
    joinedOn: joinedOn != null ? joinedOn() : this.joinedOn,
    favouritePositions: favouritePositions ?? this.favouritePositions,
    alternativePositions: alternativePositions ?? this.alternativePositions,
    photoPath: photoPath != null ? photoPath() : this.photoPath,
  );
}
