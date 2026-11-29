# Proposal

## Why

M19: the story's ending (CONCEPT 3.2; the owner's decisions 13 and 14: an ending, then free play; the sibling found
alive, with a hard choice).

## What Changes

- **The carving**: in the front wall of Harbour's concourse, beside the mission board, a doorway under a mural of
  nested arches, sealed (its hint says so) until the search's last log is read.
- **The Makers' bridge** behind it: a 26 by 30 m hall, 14 m high, in the bare shell, with a dais, the seat, eight
  rings of light standing round it (the carving made light) and bronze columns. The sibling sits in the seat.
- **The choice** at the seat: take the seat (the sibling walks free), wake Harbour together (jump drives reach twice as
  far), or pull them out and let Harbour sleep (contracts pay half as much again); or not yet. An epilogue follows;
  the journal says the survey goes on; contracts continue (free play). Asking again at the seat says how things stand.
- The sibling is drawn in the seat, or, once free, walking the concourse.
- The F hint is not drawn under an open talk (it overlapped the options).

## Capabilities

### New Capabilities
- `ending`: Harbour's bridge and the choice.

## Impact

- New: `story/ending.lua`, `tests/lua/ending_test.lua`, `tests/game/ending.lua`.
- Changed: `interior.lua` (the bridge behind the concourse), `interior/rooms.lua`, `interior/style.lua` (the carving's
  mural), `chain.lua` (sealed doors), `universe.lua` and `contracts.lua` (the endings' bonuses), `main.lua`, strings.
