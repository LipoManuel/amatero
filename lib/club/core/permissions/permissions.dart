import '../../data/models/member.dart';

/// Everything a member might try to do in the app.
enum AppAction {
  view,
  rsvp,
  viewOwnStats,
  acceptRules,
  editOwnProfile,
  viewAllAttendance,
  sendReminders,
  postAnnouncementToPlayers,
  manageTrainings,
  markAttendance,
  pickSquad,
  enterResults,
  recordCards,
  postAnnouncementToAll,
  manageMembers,

  /// Create and edit players (coach); admins manage every member.
  managePlayers,
  editSettings,
  editRules,
  editCompetitions,

  /// See what kit every player has received (coach and admin).
  viewAllEquipment,

  /// Create kinds of kit and record who received what (admin only).
  manageEquipment,
}

const _playerActions = {
  AppAction.view,
  AppAction.rsvp,
  AppAction.viewOwnStats,
  AppAction.acceptRules,
  AppAction.editOwnProfile,
};

/// The captain has no coach rights: only these extras on top of a player.
const _captainExtras = {
  AppAction.viewAllAttendance,
  AppAction.sendReminders,
  AppAction.postAnnouncementToPlayers,
};

const _coachExtras = {
  AppAction.managePlayers,
  AppAction.manageTrainings,
  AppAction.markAttendance,
  AppAction.pickSquad,
  AppAction.enterResults,
  AppAction.recordCards,
  AppAction.postAnnouncementToPlayers,
  AppAction.viewAllAttendance,
  AppAction.sendReminders,
  AppAction.viewAllEquipment,
};

/// Whether a member with [level] may perform [action].
///
/// Only admin can manage members and roles, edit the rules, edit league/cup
/// data and post announcements to everyone.
///
/// A spectator gets the admin's screens and buttons, so a demo shows
/// everything, but every write is refused: by ReadOnlyBackend in the app and
/// by the database (migration 0015).
bool can(PermissionLevel level, AppAction action) => switch (level) {
  PermissionLevel.admin || PermissionLevel.spectator => true,
  PermissionLevel.coach =>
    _playerActions.contains(action) || _coachExtras.contains(action),
  PermissionLevel.captain =>
    _playerActions.contains(action) || _captainExtras.contains(action),
  PermissionLevel.player ||
  PermissionLevel.staff => _playerActions.contains(action),
};

/// Only players count in attendance and squads. Staff never do, even though
/// they have the same rights as a player, and neither do spectators.
bool countsInAttendance(Member member) =>
    member.isPlayer &&
    member.permissionLevel != PermissionLevel.staff &&
    member.permissionLevel != PermissionLevel.spectator;

extension MemberPermissions on Member {
  bool can(AppAction action) => _can(permissionLevel, action);

  /// Read-only demo account: sees what the admin sees, changes nothing.
  bool get isSpectator => permissionLevel == PermissionLevel.spectator;

  /// Admin, or a spectator looking at the admin's screens.
  bool get seesAsAdmin =>
      permissionLevel == PermissionLevel.admin || isSpectator;
}

const _can = can;

/// The management area (Διαχείριση) is for admins and coaches only (and
/// spectators, who can look but not change anything).
bool canOpenManagement(PermissionLevel level) =>
    level == PermissionLevel.admin ||
    level == PermissionLevel.coach ||
    level == PermissionLevel.spectator;
