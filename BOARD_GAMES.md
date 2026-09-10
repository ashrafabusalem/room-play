# Room Pool and Ludo — v31

## Play

- In a joined room, open Games and select Pool or Ludo.
- The host creates a lobby. Participants explicitly join, including the host
  if they want to play. The host starts after two players join (up to four for
  Ludo). Other room members can watch.
- The host can end a stalled match and create another. Leaving the game screen
  does not leave the room or remove the player from the match.
- The main Games tab keeps same-phone Pool and Ludo available without a room.
  These are local games, not online matchmaking.

## Synchronization and rules

Room sessions use authenticated REST commands and one-second polling, not
Reverb events. The server checks room membership, host permission, current turn,
and expected session version. Stale or duplicate commands are rejected. Clients
refresh after uncertain results instead of resending moves automatically.

Pool sends shot parameters, never client-calculated results. PHP simulates the
shot; the app replays it and then applies the authoritative final positions.
Ludo rolls are generated on the server. Safe squares, captures, exact home
finishes, extra turns, and three consecutive sixes are covered by rules tests.
There are no wagers, purchases, timers, AI opponents, or matchmaking added here.

## Deployment status

The APK alone does not enable online room matches. Deploy the new board-game
controller, model, services, migration, updated API routes and game-request
controller, then run migrations and refresh Laravel caches using the server's
lsphp84 binary. Production deployment has not been performed for this change;
explicit authorization is required before uploading source or changing the live
database. Review other undeployed changes before deploying the full working tree.

## Verification

- Flutter analysis and full test suite; PHP full test suite.
- Ludo portrait previews in English and Arabic.
- Regression tests for late polling responses and authoritative Pool replay.
- Real two-device testing on the deployed API is still required. Check lobby
  joins, spectators, turn changes, reconnect, host end, and member leave.
- APK remains test-signed; it is not a store submission artifact.
