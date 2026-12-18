class TrainingSession {
  const TrainingSession({
    required this.id,
    required this.start,
    required this.end,
    required this.place,
    required this.focus,
    this.coachNote,
    this.cancelled = false,
    this.cancelReason,
    this.templateId,
    this.originalStart,
    this.moved = false,
    this.planPublished = false,
    this.bringNotes,
  });

  final String id;
  final DateTime start;
  final DateTime end;
  final String place;
  final String focus;
  final String? coachNote;
  final bool cancelled;
  final String? cancelReason;

  /// Generated from this weekly template (null for one-off sessions).
  final String? templateId;

  /// The original start when the session was moved.
  final DateTime? originalStart;
  final bool moved;

  /// Players see the session plan only once it is published.
  final bool planPublished;

  /// "Τι να φέρω".
  final String? bringNotes;

  DateTime get date => DateTime(start.year, start.month, start.day);

  Duration get length => end.difference(start);

  TrainingSession copyWith({
    DateTime? start,
    DateTime? end,
    bool? cancelled,
    String? cancelReason,
    DateTime? originalStart,
    bool? moved,
    bool? planPublished,
  }) => TrainingSession(
    id: id,
    start: start ?? this.start,
    end: end ?? this.end,
    place: place,
    focus: focus,
    coachNote: coachNote,
    cancelled: cancelled ?? this.cancelled,
    cancelReason: cancelReason ?? this.cancelReason,
    templateId: templateId,
    originalStart: originalStart ?? this.originalStart,
    moved: moved ?? this.moved,
    planPublished: planPublished ?? this.planPublished,
    bringNotes: bringNotes,
  );
}

/// late = "Θα αργήσω": counts as coming.
enum RsvpResponse {
  yes,
  no,
  none,
  late;

  bool get isComing => this == yes || this == late;
}

/// Why a member can't come (visible to the member and coach/admin only).
enum AbsenceReason { injury, work, school, personal, other }

class AbsenceNote {
  const AbsenceNote({
    required this.sessionId,
    required this.memberId,
    required this.reason,
    this.comment,
  });

  final String sessionId;
  final String memberId;
  final AbsenceReason reason;
  final String? comment;
}

class Attendance {
  const Attendance({
    required this.memberId,
    required this.sessionId,
    this.response = RsvpResponse.none,
    this.present,
    this.lateEta,
  });

  final String memberId;
  final String sessionId;
  final RsvpResponse response;

  /// Filled in by the coach after the session. Null until then.
  final bool? present;

  /// "περίπου στις 19:45" when [response] is late.
  final String? lateEta;

  Attendance copyWith({RsvpResponse? response, String? lateEta}) => Attendance(
    memberId: memberId,
    sessionId: sessionId,
    response: response ?? this.response,
    present: present,
    lateEta: (response ?? this.response) == RsvpResponse.late
        ? (lateEta ?? this.lateEta)
        : null,
  );
}

/// RSVP totals for one session, among members who count in attendance.
class AttendanceSummary {
  const AttendanceSummary({
    required this.yes,
    required this.no,
    required this.none,
    this.late = 0,
  });

  static const empty = AttendanceSummary(yes: 0, no: 0, none: 0);

  /// Coming, including those who'll be late.
  final int yes;

  /// Of [yes], how many said they'll be late.
  final int late;
  final int no;
  final int none;

  int get total => yes + no + none;
}

/// A member's answer for a match ("Θα έρθω" / "Δεν μπορώ"). Only yes, no or
/// none: there is no "late" for matches. Players read only their own row;
/// admin, coach and captain read everyone's (migration 0013).
class MatchAttendance {
  const MatchAttendance({
    required this.matchId,
    required this.memberId,
    this.response = RsvpResponse.none,
  });

  final String matchId;
  final String memberId;
  final RsvpResponse response;
}

/// Totals of [rows] for [matchId] among [players] (who count in attendance).
AttendanceSummary summarizeMatch(
  String matchId,
  Iterable<String> players,
  Iterable<MatchAttendance> rows,
) {
  final ids = players.toSet();
  var yes = 0;
  var no = 0;
  for (final r in rows) {
    if (r.matchId != matchId || !ids.contains(r.memberId)) continue;
    if (r.response.isComing) yes++;
    if (r.response == RsvpResponse.no) no++;
  }
  return AttendanceSummary(yes: yes, no: no, none: ids.length - yes - no);
}
