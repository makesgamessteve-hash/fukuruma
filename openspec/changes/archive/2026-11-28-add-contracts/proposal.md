# Proposal

## Why

M15, the second part: Harbour's mission board was scenery. The story's loop is "take a survey contract, do the
descent, come home, get paid" (CONCEPT 3 and 3.2), and a new player needs to be led through it.

## What Changes

- **The mission board** (F at it in Harbour's concourse) opens a menu: three contracts posted, or the one taken, and
  handing it in once it is done.
- **Contracts** (`contracts.lua`): a star within the drive's reach and a task there: chart (set foot on a world of
  that star) or sample (take a sample there). One at a time; paid in credits; new ones posted after each hand-in. The
  offers follow from the game's seed and how many were handed in. The first is the tutorial: the nearest star, to be
  charted. Stars carry their names from the system generator, as on the map.
- **The journal**: one line at the top of the view in a story game, saying what to do next (take a contract, the tram
  and the ramp, the seat, the map and the jump, down the chain, hand in at Harbour).
- Contract state lives in the story's (saved), so 1.0 saves load unchanged.

## Capabilities

### New Capabilities
- `contracts`: the Survey's contracts and the journal.

## Impact

- New: `contracts.lua`, `tests/lua/contracts_test.lua`. Changed: `interior.lua` (the board fixture), `main.lua`,
  strings, `tests/game/story_start.lua` (the board).
