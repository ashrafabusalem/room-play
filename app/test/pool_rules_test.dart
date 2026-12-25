import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/games/pool_rules.dart';
import 'package:room_play/games/pool_table.dart';

void resolve(
  PoolRules rules, {
  List<int> pots = const [],
  int? hit = 1,
  Set<int> before = const {1, 2, 8, 9, 10},
  bool rail = true,
  int rails = 4,
  int? called,
  int? pocket,
}) {
  rules.resolve(
    before: before,
    pots: pots,
    firstHit: hit,
    railAfterContact: rail,
    breakRails: rails,
    eightPocket: pocket,
    calledPocket: called,
  );
}

void main() {
  test('2v2 partners share groups and alternate shots', () {
    final rules = PoolRules()
      ..playerCount = 4
      ..breakShot = false;
    resolve(rules, pots: [1], hit: 1);
    expect(rules.groupFor(0), PoolGroup.solids);
    expect(rules.groupFor(2), PoolGroup.solids);
    expect(rules.groupFor(1), PoolGroup.stripes);
    expect(rules.groupFor(3), PoolGroup.stripes);
    expect(rules.player, 2);
    resolve(rules, hit: 1);
    expect(rules.player, 3);
    resolve(rules, pots: [9], hit: 9);
    expect(rules.player, 1);
    resolve(rules, hit: 1);
    expect(rules.foul, PoolFoul.wrongBall);
    expect(rules.player, 2);
    expect(rules.ballInHand, isTrue);

    rules
      ..player = 3
      ..ballInHand = false;
    resolve(rules, before: {8}, pots: [8], hit: 8, called: 2, pocket: 2);
    expect(rules.winner, 1);
  });
  test('room replay matches PHP authoritative simulation reference', () {
    // PoolSimulation::shoot(initialState(), .01, .8, .2, -.3).
    final table = PoolTable(match: true);
    table.shoot(.01, .8, spin: const Offset(.2, -.3));
    for (var i = 0; i < 7200; i++) {
      table.step(1 / 240);
    }
    expect(table.cue.position.dx, closeTo(582.2995092427714, .001));
    expect(table.cue.position.dy, closeTo(326.2616242963344, .001));
    expect(table.rules.player, 1);
    expect(table.rules.foul, PoolFoul.illegalBreak);
    expect(table.rules.ballInHand, true);
  });
  test('break stays open and legal pot retains turn', () {
    final r = PoolRules();
    resolve(r, pots: [1]);
    expect(r.playerOneGroup, isNull);
    expect(r.player, 0);
    resolve(r, pots: [9], hit: 9);
    expect(r.groupFor(0), PoolGroup.stripes);
    expect(r.groupFor(1), PoolGroup.solids);
    resolve(r, pots: [10], hit: 10);
    expect(r.player, 0);
    resolve(r, hit: 11);
    expect(r.player, 1);
    expect(r.ballInHand, false);
  });
  test(
    'wrong ball, no contact, no rail and scratch give opponent ball in hand',
    () {
      for (final entry in [
        PoolFoul.wrongBall,
        PoolFoul.noContact,
        PoolFoul.noRail,
        PoolFoul.scratch,
      ]) {
        final r = PoolRules()
          ..breakShot = false
          ..playerOneGroup = PoolGroup.solids;
        resolve(
          r,
          hit: entry == PoolFoul.noContact
              ? null
              : entry == PoolFoul.wrongBall
              ? 9
              : 1,
          rail: entry != PoolFoul.noRail,
          pots: entry == PoolFoul.scratch ? [0] : [],
        );
        expect(r.foul, entry);
        expect(r.player, 1);
        expect(r.ballInHand, true);
      }
    },
  );
  test(
    'eight requires previously cleared group and called pocket without foul',
    () {
      for (final scenario in [
        'legal',
        'early',
        'wrongPocket',
        'scratch',
        'uncalled',
      ]) {
        final r = PoolRules()
          ..breakShot = false
          ..playerOneGroup = PoolGroup.solids;
        resolve(
          r,
          before: scenario == 'early' ? {1, 8, 9} : {8, 9},
          hit: 8,
          pots: scenario == 'scratch' ? [8, 0] : [8],
          called: scenario == 'uncalled' ? null : 2,
          pocket: scenario == 'wrongPocket' ? 3 : 2,
        );
        expect(r.winner, scenario == 'legal' ? 0 : 1, reason: scenario);
      }
    },
  );
  test(
    'eight on break does not win or assign groups; insufficient break fouls',
    () {
      final r = PoolRules();
      resolve(r, pots: [8]);
      expect(r.winner, isNull);
      expect(r.playerOneGroup, isNull);
      final weak = PoolRules();
      resolve(weak, rails: 2);
      expect(weak.foul, PoolFoul.illegalBreak);
    },
  );
  test('simulation is consistent at 30, 60 and 120 frames per second', () {
    final tables = [for (var i = 0; i < 3; i++) PoolTable()];
    for (var index = 0; index < 3; index++) {
      final fps = [30, 60, 120][index];
      tables[index].shoot(.01, .85);
      for (var i = 0; i < fps * 4; i++) {
        tables[index].step(1 / fps);
      }
    }
    for (var i = 0; i < 16; i++) {
      expect(
        (tables[0].balls[i].position - tables[2].balls[i].position).distance,
        lessThan(.001),
      );
      expect(
        (tables[1].balls[i].position - tables[2].balls[i].position).distance,
        lessThan(.001),
      );
    }
  });
  test('aim predictor finds the first rack ball and rejects invalid input', () {
    final t = PoolTable();
    expect(t.aim(0).hit?.number, 1);
    expect(t.shoot(double.nan, .5), false);
    t.scratch = true;
    expect(t.placeCue(const Offset(double.nan, 20)), false);
  });
}
