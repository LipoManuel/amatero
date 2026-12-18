import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/repositories/repository_providers.dart';

/// Matches, goals, assists and cards per season of one member.
final playerSeasonStatsProvider = FutureProvider.autoDispose
    .family<List<PlayerSeasonStats>, String>(
      (ref, memberId) =>
          ref.watch(memberRepositoryProvider).fetchPlayerSeasonStats(memberId),
    );

/// A URL for a stored player photo (signed for an hour on Supabase).
final playerPhotoUrlProvider = FutureProvider.autoDispose
    .family<String?, String>(
      (ref, path) => ref.watch(memberRepositoryProvider).playerPhotoUrl(path),
    );

/// Height, weight, foot and photo: the member themselves, an admin, or a
/// coach for players (as the profile guard of migration 0008).
bool canEditPlayerProfile(Member? me, Member target) =>
    me != null && (me.id == target.id || canEditClubFields(me, target));

/// Positions and the date joined: an admin, or a coach for other players.
bool canEditClubFields(Member? me, Member target) {
  if (me == null) return false;
  // A spectator sees the admin's buttons; saving is refused.
  if (me.permissionLevel == PermissionLevel.admin ||
      me.permissionLevel == PermissionLevel.spectator) {
    return true;
  }
  return me.permissionLevel == PermissionLevel.coach &&
      target.permissionLevel == PermissionLevel.player &&
      me.id != target.id;
}
