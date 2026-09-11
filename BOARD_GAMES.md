# Room Pool and Ludo — v31

## Games catalogue — v33

Searchable bilingual cards replace mock online-player totals with supported
player counts. Create game selects a room owned by the signed-in user (or opens
the existing room-creation form); Join game lets the user choose a room. Neither
action creates a match merely by browsing. The game lobby remains the place to
create/start the match. Room membership counts are labelled as room counts,
not running-match counts. The picker follows all room-list pages and uses the
explicit host identity, including when the host is not currently a member.

Pool/Ludo retain same-phone play separately. Spy/Truth or Dare open the room so
players can take seats before entering the game. Color Clash is visibly marked
not live in this catalogue while deployment is deferred; enable its catalogue
entry only after the card API is deployed. No emulator or server deployment was
used for this UI phase.

## Color Clash — v32

The Home Games category now opens the Games catalogue. Color Clash is an
original UNO-style, colour-matching room game for 2–4 players with private
hands, spectators, wild colour selection, skip/reverse/draw cards and a ONE!
declaration toggle. It uses explicit house rules shown in both languages:
no penalty stacking or challenges, reverse skips with two players, draw-four
requires no matching-colour card, and a missed declaration adds two cards.
Drawing allows playing only the new card or passing. First empty hand wins.
There is no offline/AI mode or multi-round scoring for this game yet.

The server shuffles and validates cards. Responses contain only the viewer's
hand, opponents' counts and public table state, never the deck or other hands.
Existing board-game storage supports it without another migration.
The new card-game API has not yet been deployed; it needs its service,
controller/game-request changes and route allowlist installed.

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

Deployed to api.roomsplay.com on 2026-09-10 with owner authorization. Only the
board-game controller, model, services, migration, game-request controller and
six new routes were installed. Unrelated pending favourites changes were not
deployed. The additive migration ran using lsphp84, the route cache was cleared,
and a queue restart signal was sent.

Database and previous-file backups are retained privately on the server at
`/root/roomplay-v31-kSCRnvpk/`. Server smoke tests passed create/join/start/action/
guest-refresh/finish for both games; all test records were rolled back. HTTPS
checks returned 401 for protected game routes and 200 for admin login/content.

## Verification

- Flutter analysis and full test suite; PHP full test suite.
- Ludo portrait previews in English and Arabic.
- Regression tests for late polling responses and authoritative Pool replay.
- Real two-device testing on the deployed API is still required. Check lobby
  joins, spectators, turn changes, reconnect, host end, and member leave.
- APK remains test-signed; it is not a store submission artifact.
