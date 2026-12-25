enum PoolGroup { solids, stripes }

enum PoolFoul { scratch, noContact, wrongBall, noRail, illegalBreak }

/// Casual eight-ball: call the eight pocket; other pots are automatic.
/// An eight on the break is re-spotted. No currency or network results.
class PoolRules {
  int player = 0;
  int playerCount = 2;
  int? winner;
  PoolGroup? playerOneGroup;
  bool breakShot = true;
  bool ballInHand = false;
  PoolFoul? foul;
  PoolGroup? groupFor(int player) => playerOneGroup == null
      ? null
      : player.isEven
      ? playerOneGroup
      : playerOneGroup == PoolGroup.solids
      ? PoolGroup.stripes
      : PoolGroup.solids;
  static PoolGroup groupOf(int number) =>
      number < 8 ? PoolGroup.solids : PoolGroup.stripes;
  bool owns(int number, int p) =>
      number != 0 && number != 8 && groupOf(number) == groupFor(p);
  bool legalTarget(int number, Set<int> remaining) {
    if (number == 0) return false;
    if (breakShot) return true;
    if (groupFor(player) == null) return number != 8;
    return remaining.any((n) => owns(n, player))
        ? owns(number, player)
        : number == 8;
  }

  void resolve({
    required Set<int> before,
    required List<int> pots,
    required int? firstHit,
    required bool railAfterContact,
    required int breakRails,
    required int? eightPocket,
    required int? calledPocket,
  }) {
    final shooter = player;
    final team = shooter % 2;
    final wasBreak = breakShot;
    foul = pots.contains(0)
        ? PoolFoul.scratch
        : firstHit == null
        ? PoolFoul.noContact
        : !legalTarget(firstHit, before)
        ? PoolFoul.wrongBall
        : wasBreak && pots.where((n) => n != 0).isEmpty && breakRails < 4
        ? PoolFoul.illegalBreak
        : !wasBreak && pots.isEmpty && !railAfterContact
        ? PoolFoul.noRail
        : null;
    if (pots.contains(8) && !wasBreak) {
      final cleared =
          groupFor(shooter) != null && !before.any((n) => owns(n, shooter));
      winner =
          cleared &&
              foul == null &&
              calledPocket != null &&
              calledPocket == eightPocket
          ? team
          : 1 - team;
      return;
    }
    if (!wasBreak && foul == null && playerOneGroup == null) {
      final colored = pots.where((n) => n != 0 && n != 8);
      if (colored.isNotEmpty) {
        final g = groupOf(colored.first);
        playerOneGroup = team == 0
            ? g
            : g == PoolGroup.solids
            ? PoolGroup.stripes
            : PoolGroup.solids;
      }
    }
    final continues =
        foul == null &&
        pots.any((n) => n != 0 && n != 8 && (wasBreak || owns(n, shooter)));
    if (playerCount == 4) {
      player = (shooter + (continues ? 2 : 1)) % 4;
    } else if (!continues) {
      player = 1 - shooter;
    }
    breakShot = false;
    ballInHand = foul != null;
  }
}
