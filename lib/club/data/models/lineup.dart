import 'member.dart';

/// Where a starter stands on the lineup pitch (migration 0009).
///
/// [x]: 0 = left touchline, 1 = right touchline.
/// [y]: 0 = the opponent's goal line (top), 1 = our goal line (bottom).
class LineupSpot {
  const LineupSpot({required this.slot, required this.x, required this.y});

  /// The position label under the card, one of [Position.pitchPositions].
  final Position slot;
  final double x;
  final double y;

  LineupSpot movedTo(double x, double y) =>
      LineupSpot(slot: slot, x: x.clamp(0, 1), y: y.clamp(0, 1));

  @override
  bool operator ==(Object other) =>
      other is LineupSpot && other.slot == slot && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(slot, x, y);
}

/// A playing system and the default spot of each of its eleven players,
/// goalkeeper first.
class Formation {
  const Formation(this.label, this.spots);

  /// "4-3-1-2". Stored in matches.formation.
  final String label;
  final List<LineupSpot> spots;

  static Formation? byLabel(String? label) {
    for (final f in all) {
      if (f.label == label) return f;
    }
    return null;
  }

  static const fallback = f4312;

  static const _gk = LineupSpot(slot: Position.goalkeeper, x: .5, y: .9);
  static const _cb = Position.centreBack;
  static const _fb = Position.fullBack;
  static const _dm = Position.defensiveMidfielder;
  static const _cm = Position.centralMidfielder;
  static const _am = Position.attackingMidfielder;
  static const _w = Position.winger;
  static const _st = Position.striker;

  static const f442 = Formation('4-4-2', [
    _gk,
    LineupSpot(slot: _fb, x: .12, y: .7),
    LineupSpot(slot: _cb, x: .37, y: .74),
    LineupSpot(slot: _cb, x: .63, y: .74),
    LineupSpot(slot: _fb, x: .88, y: .7),
    LineupSpot(slot: _w, x: .12, y: .44),
    LineupSpot(slot: _cm, x: .37, y: .48),
    LineupSpot(slot: _cm, x: .63, y: .48),
    LineupSpot(slot: _w, x: .88, y: .44),
    LineupSpot(slot: _st, x: .37, y: .2),
    LineupSpot(slot: _st, x: .63, y: .2),
  ]);

  static const f433 = Formation('4-3-3', [
    _gk,
    LineupSpot(slot: _fb, x: .12, y: .7),
    LineupSpot(slot: _cb, x: .37, y: .74),
    LineupSpot(slot: _cb, x: .63, y: .74),
    LineupSpot(slot: _fb, x: .88, y: .7),
    LineupSpot(slot: _cm, x: .25, y: .48),
    LineupSpot(slot: _dm, x: .5, y: .54),
    LineupSpot(slot: _cm, x: .75, y: .48),
    LineupSpot(slot: _w, x: .15, y: .22),
    LineupSpot(slot: _st, x: .5, y: .16),
    LineupSpot(slot: _w, x: .85, y: .22),
  ]);

  static const f4231 = Formation('4-2-3-1', [
    _gk,
    LineupSpot(slot: _fb, x: .12, y: .7),
    LineupSpot(slot: _cb, x: .37, y: .74),
    LineupSpot(slot: _cb, x: .63, y: .74),
    LineupSpot(slot: _fb, x: .88, y: .7),
    LineupSpot(slot: _dm, x: .36, y: .54),
    LineupSpot(slot: _dm, x: .64, y: .54),
    LineupSpot(slot: _w, x: .14, y: .34),
    LineupSpot(slot: _am, x: .5, y: .36),
    LineupSpot(slot: _w, x: .86, y: .34),
    LineupSpot(slot: _st, x: .5, y: .14),
  ]);

  static const f4312 = Formation('4-3-1-2', [
    _gk,
    LineupSpot(slot: _fb, x: .12, y: .7),
    LineupSpot(slot: _cb, x: .37, y: .74),
    LineupSpot(slot: _cb, x: .63, y: .74),
    LineupSpot(slot: _fb, x: .88, y: .7),
    LineupSpot(slot: _cm, x: .22, y: .5),
    LineupSpot(slot: _dm, x: .5, y: .54),
    LineupSpot(slot: _cm, x: .78, y: .5),
    LineupSpot(slot: _am, x: .5, y: .32),
    LineupSpot(slot: _st, x: .34, y: .15),
    LineupSpot(slot: _st, x: .66, y: .15),
  ]);

  static const f352 = Formation('3-5-2', [
    _gk,
    LineupSpot(slot: _cb, x: .25, y: .73),
    LineupSpot(slot: _cb, x: .5, y: .76),
    LineupSpot(slot: _cb, x: .75, y: .73),
    LineupSpot(slot: _w, x: .1, y: .46),
    LineupSpot(slot: _cm, x: .32, y: .5),
    LineupSpot(slot: _dm, x: .5, y: .56),
    LineupSpot(slot: _cm, x: .68, y: .5),
    LineupSpot(slot: _w, x: .9, y: .46),
    LineupSpot(slot: _st, x: .37, y: .18),
    LineupSpot(slot: _st, x: .63, y: .18),
  ]);

  static const f532 = Formation('5-3-2', [
    _gk,
    LineupSpot(slot: _fb, x: .08, y: .62),
    LineupSpot(slot: _cb, x: .3, y: .74),
    LineupSpot(slot: _cb, x: .5, y: .76),
    LineupSpot(slot: _cb, x: .7, y: .74),
    LineupSpot(slot: _fb, x: .92, y: .62),
    LineupSpot(slot: _cm, x: .25, y: .46),
    LineupSpot(slot: _dm, x: .5, y: .5),
    LineupSpot(slot: _cm, x: .75, y: .46),
    LineupSpot(slot: _st, x: .37, y: .18),
    LineupSpot(slot: _st, x: .63, y: .18),
  ]);

  static const all = [f442, f433, f4231, f4312, f352, f532];
}

/// How well [slot] suits [member], from the positions on their profile.
enum PositionFit { favourite, alternative, other }

PositionFit positionFit(Member member, Position slot) {
  if (member.shownFavouritePositions.any((p) => p.pitchSpot == slot)) {
    return PositionFit.favourite;
  }
  if (member.alternativePositions.any((p) => p.pitchSpot == slot)) {
    return PositionFit.alternative;
  }
  return PositionFit.other;
}

/// What the coach saves: formation, starters and substitutes. Together they
/// are the squad of the match.
class LineupInput {
  const LineupInput({
    required this.formation,
    required this.starters,
    required this.substitutes,
  });

  final String formation;

  /// memberId → spot. At most 11.
  final Map<String, LineupSpot> starters;
  final List<String> substitutes;
}

/// The position label for a card dropped at ([x], [y]) on the pitch.
Position slotAt(double x, double y) {
  final wide = x < .2 || x > .8;
  if (y > .83) return Position.goalkeeper;
  if (y > .62) {
    return x < .22 || x > .78 ? Position.fullBack : Position.centreBack;
  }
  if (y > .52) return wide ? Position.winger : Position.defensiveMidfielder;
  if (y > .4) return wide ? Position.winger : Position.centralMidfielder;
  if (y > .27) return wide ? Position.winger : Position.attackingMidfielder;
  return wide ? Position.winger : Position.striker;
}

/// Back to front, left to right: the order used to move players between
/// formations.
int _byLine(LineupSpot a, LineupSpot b) {
  final dy = b.y.compareTo(a.y);
  return dy != 0 ? dy : a.x.compareTo(b.x);
}

/// Puts the starters of [current] on the spots of [formation]: the deepest
/// player takes the deepest spot, and so on. Extra spots stay empty.
Map<String, LineupSpot> applyFormation(
  Map<String, LineupSpot> current,
  Formation formation,
) {
  final players = current.entries.toList()
    ..sort((a, b) => _byLine(a.value, b.value));
  final spots = [...formation.spots]..sort(_byLine);
  return {
    for (var i = 0; i < players.length && i < spots.length; i++)
      players[i].key: spots[i],
  };
}

/// The spots of [formation] nobody stands near: where the empty places
/// are drawn and where a new starter goes.
List<LineupSpot> emptySpots(
  Map<String, LineupSpot> starters,
  Formation formation,
) {
  final free = [...formation.spots];
  for (final s in starters.values) {
    if (free.isEmpty) break;
    var best = 0;
    var bestDist = double.infinity;
    for (var i = 0; i < free.length; i++) {
      final dx = free[i].x - s.x, dy = free[i].y - s.y;
      final d = dx * dx + dy * dy;
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    free.removeAt(best);
  }
  return free;
}

/// A first starting eleven from [squad]: for each spot of [formation]
/// (goalkeeper first) the first free player who has it as a favourite
/// position, then as an alternative, then anyone who isn't a goalkeeper.
/// [squad] should be sorted by preference (e.g. shirt number).
Map<String, LineupSpot> autoLineup(Formation formation, List<Member> squad) {
  final free = [...squad];
  final result = <String, LineupSpot>{};
  for (final spot in formation.spots) {
    Member? pick;
    for (final fit in [PositionFit.favourite, PositionFit.alternative]) {
      pick = free.where((m) => positionFit(m, spot.slot) == fit).firstOrNull;
      if (pick != null) break;
    }
    pick ??= free
        .where(
          (m) =>
              spot.slot == Position.goalkeeper ||
              positionFit(m, Position.goalkeeper) == PositionFit.other,
        )
        .firstOrNull;
    if (pick == null) continue;
    free.remove(pick);
    result[pick.id] = spot;
  }
  return result;
}
