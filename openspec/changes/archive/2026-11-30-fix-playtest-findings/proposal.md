# Proposal

## Why

Ten bot playthroughs (tools/bots) reached the ending in 4 of 11 games. The rest got stuck on these:
- a Drop Ship that could not get back to its orbiting station;
- a crash when a doll with boarders aboard was recalled;
- contracts and story threads that sent the Commander to stars with nowhere to land;
- deaths from heat and a stolen Land Explorer, with nothing in the journal about either.

The owner asked for all four to be fixed and for the bot tools to be kept.

## What Changes

- **The Drop Ship and its station:**
  - On autopilot to a station, the Drop Ship flies up to six times the station's orbital speed, so it catches the station up on any world.
  - Once it arrives, it keeps pace beside the station until the Commander steers, boards or leaves.
  - High up with no Continental Explorer out, O targets its station.
- **Boarders go with a recalled doll:** a boarding party whose doll was recalled is dropped (it crashed before).
- **Worlds to land on:** contract offers and the story's star picks choose only stars whose range world has ground
  (`universe.welcoming`), unless no star in reach has one.
- **Journal warnings:**
  - On foot, at more than 60 K away from 293 K with suit power below half, the journal names the temperature and power and says to get back inside.
  - When a doll is stolen, the journal says to follow its beacon and take it back on foot.
- **Bot tools:** `tools/bots/` (the playthrough bot, `run.sh`, `summarize.py`), run by hand; not in the test suite.

## Impact

- `data/scripts/chain.lua`, `thieves.lua`, `universe.lua`, `contracts.lua`, `story.lua`, `strings/en.lua`.
- New `tests/lua/playtest_fixes_test.lua`; new `tools/bots/`.
