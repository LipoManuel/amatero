import 'football_match.dart';
import 'member.dart';

/// A club in the competitions: our team (isUs) or an opponent.
class Team {
  const Team({
    required this.id,
    required this.name,
    this.shortName,
    this.isUs = false,
    this.crestUrl,
  });

  final String id;
  final String name;
  final String? shortName;
  final bool isUs;

  /// The team's badge: a public URL in the team-crests bucket (migration
  /// 0012), or null for the round badge with the initial.
  final String? crestUrl;
}

enum MatchEventType { goal, assist }

/// A goal or an assist in a match.
class MatchEvent {
  const MatchEvent({
    required this.id,
    required this.matchId,
    required this.memberId,
    required this.type,
    this.minute,
  });

  final String id;
  final String matchId;
  final String memberId;
  final MatchEventType type;
  final int? minute;
}

/// The editable fields of a member. Null means "not set / unchanged".
class MemberInput {
  const MemberInput({
    this.email,
    this.fullName,
    this.title,
    this.level,
    this.shirtNumber,
    this.position,
    this.phone,
    this.isInjured,
  });

  final String? email;
  final String? fullName;
  final String? title;
  final PermissionLevel? level;
  final int? shirtNumber;
  final Position? position;
  final String? phone;
  final bool? isInjured;

  /// The JSON the manage-member function accepts from [caller]. A coach may
  /// only send name, number, position, phone and injury (and the level
  /// "player" plus the email when creating).
  Map<String, Object?> toJson({
    required PermissionLevel caller,
    required bool creating,
  }) {
    final isAdmin = caller == PermissionLevel.admin;
    return {
      if (creating) 'email': email,
      'full_name': fullName,
      if (isAdmin) 'title': title,
      if (isAdmin || creating)
        'level': isAdmin ? (level ?? PermissionLevel.player).name : 'player',
      'shirt_number': shirtNumber,
      'position': position?.dbValue,
      'phone': phone,
      if (isInjured != null) 'is_injured': isInjured,
      if (isAdmin && !creating && email != null) 'email': email,
    };
  }
}

/// Result of creating a member: the new id and, unless an invite email was
/// sent, the temporary password to hand over (shown once).
class CreatedMember {
  const CreatedMember({required this.memberId, this.temporaryPassword});

  final String memberId;
  final String? temporaryPassword;
}

/// The editable fields of a fixture.
class MatchInput {
  const MatchInput({
    required this.competition,
    required this.season,
    required this.roundLabel,
    required this.opponentId,
    required this.isHome,
    required this.kickoff,
    this.venue,
    this.meetTime,
    this.cupPhase,
  });

  final Competition competition;

  /// Required for cup matches, ignored for league matches.
  final CupPhase? cupPhase;
  final String season;
  final String roundLabel;
  final String opponentId;
  final bool isHome;
  final DateTime kickoff;
  final String? venue;
  final DateTime? meetTime;
}

/// The editable fields of a training session.
class TrainingInput {
  const TrainingInput({
    required this.start,
    required this.end,
    required this.place,
    this.focus,
    this.coachNote,
    this.bringNotes,
  });

  final DateTime start;
  final DateTime end;
  final String place;
  final String? focus;
  final String? coachNote;
  final String? bringNotes;
}

/// Football seasons run from July to June: "2026-27".
String seasonOf(DateTime date) {
  final startYear = date.month >= 7 ? date.year : date.year - 1;
  final end = (startYear + 1) % 100;
  return '$startYear-${end.toString().padLeft(2, '0')}';
}
