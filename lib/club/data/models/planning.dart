/// A fixed weekly training slot, e.g. every Monday 19:30–21:00.
/// Times are minutes after midnight (Athens time).
class TrainingTemplate {
  const TrainingTemplate({
    required this.id,
    required this.weekday,
    required this.startMinutes,
    required this.endMinutes,
    required this.place,
    required this.validFrom,
    this.defaultFocus,
    this.validTo,
    this.active = true,
  });

  final String id;

  /// 1 = Monday … 7 = Sunday.
  final int weekday;
  final int startMinutes;
  final int endMinutes;
  final String place;
  final String? defaultFocus;
  final DateTime validFrom;
  final DateTime? validTo;
  final bool active;

  static String formatMinutes(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  static int parseMinutes(String hhmm) {
    final parts = hhmm.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}

enum ExerciseCategory {
  warmup('warmup'),
  technique('technique'),
  tactics('tactics'),
  fitness('fitness'),
  setPieces('set_pieces'),
  goalkeepers('goalkeepers'),
  cooldown('cooldown');

  const ExerciseCategory(this.dbValue);

  final String dbValue;

  static ExerciseCategory fromDb(String value) =>
      values.firstWhere((c) => c.dbValue == value, orElse: () => technique);
}

enum ExerciseIntensity { low, medium, high }

enum ExerciseMedia { none, youtube, image }

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.category,
    this.description = '',
    this.purpose = '',
    this.benefits = '',
    this.durationMin = 15,
    this.minPlayers = 1,
    this.maxPlayers,
    this.intensity = ExerciseIntensity.medium,
    this.equipment,
    this.mediaType = ExerciseMedia.none,
    this.youtubeUrl,
    this.imagePath,
    this.archived = false,
  });

  final String id;
  final String name;
  final ExerciseCategory category;

  /// How to run it.
  final String description;

  /// Why we do it.
  final String purpose;

  /// Where it helps us.
  final String benefits;
  final int durationMin;
  final int minPlayers;
  final int? maxPlayers;
  final ExerciseIntensity intensity;
  final String? equipment;
  final ExerciseMedia mediaType;
  final String? youtubeUrl;

  /// Path in the exercise-media storage bucket.
  final String? imagePath;
  final bool archived;

  String? get youtubeId => youtubeIdOf(youtubeUrl);

  String? get youtubeThumbnail {
    final id = youtubeId;
    return id == null ? null : 'https://img.youtube.com/vi/$id/hqdefault.jpg';
  }

  /// Whether [players] expected players can run this exercise.
  bool fits(int players) =>
      players >= minPlayers && (maxPlayers == null || players <= maxPlayers!);

  Exercise copyWith({bool? archived, String? imagePath}) => Exercise(
    id: id,
    name: name,
    category: category,
    description: description,
    purpose: purpose,
    benefits: benefits,
    durationMin: durationMin,
    minPlayers: minPlayers,
    maxPlayers: maxPlayers,
    intensity: intensity,
    equipment: equipment,
    mediaType: mediaType,
    youtubeUrl: youtubeUrl,
    imagePath: imagePath ?? this.imagePath,
    archived: archived ?? this.archived,
  );
}

/// The YouTube video id of [url], or null when it isn't a YouTube link.
/// Handles youtube.com/watch?v=, youtu.be/, /shorts/ and /embed/ links.
String? youtubeIdOf(String? url) {
  if (url == null || url.trim().isEmpty) return null;
  final uri = Uri.tryParse(url.trim());
  if (uri == null || !uri.hasScheme) return null;
  final host = uri.host.replaceFirst('www.', '').replaceFirst('m.', '');
  String? id;
  if (host == 'youtu.be') {
    id = uri.pathSegments.isEmpty ? null : uri.pathSegments.first;
  } else if (host == 'youtube.com' || host == 'music.youtube.com') {
    if (uri.pathSegments.isNotEmpty &&
        const {'shorts', 'embed', 'live'}.contains(uri.pathSegments.first) &&
        uri.pathSegments.length > 1) {
      id = uri.pathSegments[1];
    } else {
      id = uri.queryParameters['v'];
    }
  }
  if (id == null) return null;
  return RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id) ? id : null;
}

/// One exercise in a session's plan.
class SessionExercise {
  const SessionExercise({
    required this.id,
    required this.sessionId,
    required this.exerciseId,
    required this.sortOrder,
    this.durationMin,
    this.notes,
  });

  final String id;
  final String sessionId;
  final String exerciseId;
  final int sortOrder;

  /// Overrides the exercise's own duration for this session.
  final int? durationMin;
  final String? notes;

  SessionExercise copyWith({
    int? sortOrder,
    int? durationMin,
    String? notes,
    bool clearDuration = false,
  }) => SessionExercise(
    id: id,
    sessionId: sessionId,
    exerciseId: exerciseId,
    sortOrder: sortOrder ?? this.sortOrder,
    durationMin: clearDuration ? null : (durationMin ?? this.durationMin),
    notes: notes ?? this.notes,
  );
}

/// Attendance statistics of one player for the current season.
class PlayerStats {
  const PlayerStats({
    required this.memberId,
    required this.fullName,
    this.shirtNumber,
    this.sessionsTotal = 0,
    this.attended = 0,
    this.attendancePct,
    this.last4Total = 0,
    this.last4Attended = 0,
    this.last4Pct,
    this.currentStreak = 0,
    this.lastAbsence,
    this.answered = 0,
    this.responseRate,
    this.noShows = 0,
    this.matchesPlayed = 0,
  });

  final String memberId;
  final String fullName;
  final int? shirtNumber;
  final int sessionsTotal;
  final int attended;
  final double? attendancePct;
  final int last4Total;
  final int last4Attended;
  final double? last4Pct;
  final int currentStreak;
  final DateTime? lastAbsence;
  final int answered;
  final double? responseRate;

  /// Said "yes" but was marked absent.
  final int noShows;
  final int matchesPlayed;

  /// Below 50% over the last 4 weeks.
  bool get atRisk => last4Total > 0 && (last4Pct ?? 0) < 50;
}

/// Team attendance for one past session.
class SessionAttendanceStat {
  const SessionAttendanceStat({
    required this.sessionId,
    required this.startsAt,
    required this.weekday,
    required this.present,
    required this.expected,
    this.pct,
  });

  final String sessionId;
  final DateTime startsAt;
  final int weekday;
  final int present;
  final int expected;
  final double? pct;
}

/// Team attendance averages (aggregate only).
class TeamAverage {
  const TeamAverage({this.seasonPct, this.last4Pct});

  final double? seasonPct;
  final double? last4Pct;
}
