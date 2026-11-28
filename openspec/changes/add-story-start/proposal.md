# Proposal

## Why

M15, the first part: the game has no beginning. A new game starts on the old test pad, crates and test spheres
included. The story (CONCEPT 3.2) starts at Harbour: the Commander walks the dock, goes aboard their Jump Ship and
launches, without a cut. This change builds that start; the contracts and the journal follow in their own changes.

## What Changes

- **A title screen** for games started by a player: continue, or a new game (brother or sister: Castor or Mira; the
  death mode; a new random universe). Scenarios, tests and `--sandbox` (`?sandbox` on the web) start as before, on
  the range with every doll out; the engine tells the game which (`fk.story`).
- **`game.new_game({sibling, death, seed})`**: sets the world seed, resets the simulation and starts at Harbour. The
  sibling is kept in the story's state (saved).
- **Harbour, the eighth doll** (`dolls/harbour.lua`: 2,880 km, in orbit of the home world, fixed, no cockpit): it
  berths the Jump Ship in its hangar like every doll holds the next. Its main deck is a concourse (where the mission
  board will stand) and a short corridor of rooms; its bridge is not there to find (M19).
- **Launching and docking.** At the docked Jump Ship's seat, F launches it (the existing launch). Back in Harbour's
  system, going up from the Jump Ship (B) docks it: the Commander stands up from the same seat in the berth. A docked
  doll keeps what it is (its hold, modules, wear, ID), where a recalled doll was made anew.
- **Crews.** Suited, helmeted figures walk Harbour's concourse and corridor: the Exosuit's model at human size, in
  several liveries (presentation only, no faces, nothing to talk to yet).
- **No test pad in a story game**: the deck, the crates, the tower, the spheres and the model ship are the sandbox's.

## Design notes

- Harbour is a doll, so the hangar, tram, ramp, launch and walk code are reused as they are. The walk state already
  holds one doll docked in another (`walk.docked`): the Commander walks Harbour, then the docked Jump Ship.
- `chain.install` takes the start it builds: the classic one (`chain.START`) or the story's (Harbour alone, the
  Jump Ship in its hold, the Commander walking the concourse).
- A doll in a hold is a count today. Harbour keeps the docked Jump Ship's table (`kept`), and deploying a kind that
  has one puts that table back instead of making a new doll.
- `here(nil)` is false: dolls whose parent is docked away are not reachable, and nothing indexes a missing doll.
- Saves of 1.0 have no Harbour and load as before.

## Capabilities

### New Capabilities
- `story-start`: the title screen, a new game, and the start at Harbour.

### Modified Capabilities
- `doll-chain`: a doll docked whole; Harbour.

## Impact

- New: `dolls/harbour.lua`, `title.lua`, `crew.lua`, `tests/game/story_start.lua`, `tests/lua/story_start_test.lua`.
- Changed: `chain.lua`, `interior.lua`, `main.lua`, `menu.lua`, `story.lua`, strings; `cli.c`, `app.c` (`--sandbox`,
  `fk.story`); `web/shell.html`, `tests/web/smoke.mjs` (`?sandbox`).
