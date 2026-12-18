class ClubSettings {
  const ClubSettings({
    this.yellowsPerSuspension = 5,
    this.rsvpLockHours = 2,
    this.lockHoursSupported = true,
    this.matchRsvpLockHours = 3,
  });

  /// Yellow cards that lead to a one-match suspension.
  final int yellowsPerSuspension;

  /// Answers close this many hours before a session.
  final int rsvpLockHours;

  /// False until migration 0007 adds the setting to the database.
  final bool lockHoursSupported;

  /// Answers for a match close this many hours before kickoff (0013).
  final int matchRsvpLockHours;

  /// Whether answers for a match kicking off at [kickoff] are closed.
  bool isMatchLocked(DateTime kickoff, {DateTime? now}) =>
      (now ?? DateTime.now()).isAfter(
        kickoff.subtract(Duration(hours: matchRsvpLockHours)),
      );

  /// Whether answers for a session starting at [start] are closed.
  bool isLocked(DateTime start, {DateTime? now}) => (now ?? DateTime.now())
      .isAfter(start.subtract(Duration(hours: rsvpLockHours)));
}
