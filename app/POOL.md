# Pool build v30

This release is a local game: two players share one phone, or choose solo practice
from New rack. It has no online matchmaking, authoritative server simulation,
currency rewards, or match persistence yet.

## Controls

The game requests landscape and restores normal orientation when leaving.
Touch the table to aim; the bottom slider makes fine angle adjustments. Pull the
power bar down and release it to strike. The cue-ball control applies approximate
follow/draw and side spin; Centre resets it. After a foul, tap a clear position
for the cue ball. Tap the intended pocket before attempting the eight.

## Rules

Casual eight-ball uses solids/stripes, open table after the break, retention on a
legal own-group pot, wrong-first-contact/no-contact/no-rail/scratch fouls, ball in
hand, and a called pocket on the eight. The eight must be attempted on a separate
shot after clearing your group. Eight on break is automatically re-spotted.
An insufficient break gives the opponent ball in hand.

This is not a full tournament rules implementation: ordinary balls do not need
called pockets, and the choice of re-rack versus accepting a break is simplified.
Reference: [WPA Rules of Play, sections 3 and 4](https://www.wpapool.com/wp-content/uploads/2026/01/2026.01.02-WPA-Rules.pdf).

## Implementation and validation

PoolTable uses a fixed 240 Hz simulation with rolling resistance, equal-mass ball
collisions, cushions and pockets. Spin is an approximation, not a full rigid-body
model; there are no jump or masse shots. PoolRules resolves a completed shot from
the state before the strike and its contact/pocket events. Both are separate from
the screen so networking can eventually submit shot intent rather than client
scores. Future online play still requires an authoritative server implementation.

The felt/rail painter is cached separately from the moving-ball painter. Short
original impact sounds are synthesized as PCM WAV and preloaded with audioplayers.
Native sound is optional: failure does not interrupt gameplay.

Tests cover break rules, groups, fouls, eight outcomes, 30/60/120 fps equivalence,
aim prediction, and real pull-release gestures in EN/AR. Golden previews cover
both landscape layouts. Native audio and perceived control quality still need
testing on an Android device; none was connected during this build.
