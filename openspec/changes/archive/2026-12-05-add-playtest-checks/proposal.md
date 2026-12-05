## Why

The design review (`docs/IMPROVEMENT_PLAN.md`, phase F) found the target feeling of each stage and free play after the
ending written down nowhere, and no check that the loop keeps its promises. This change writes them down and checks them.

## What Changes

- **A new `experience` spec:** the target feeling and a number to hold for each stage (the board, the descent, on foot,
  the return), the three pillars from phases A to E in one place (distance sets difficulty; stakes are firm but fair; credits
  always have a use), and the checks that hold them.
- **Free play after the ending:** the contracts go on, the higher tiers stay open and the licences, the drive and the
  officers' choices carry on (`ending` spec), with a Lua test.
- **Bot checks** (`tools/bots/playthrough_test.lua` and `summarize.py`): a tier 1 contract takes at most 25 minutes of
  game time; a trip on foot ends by choice (a return on low power or a warning), not by running out; by contract 15,
  credits have been spent on at least two kinds of sink.
- **The owner's playtest:** a checklist (`docs/PLAYTEST.md`), three contracts in a row, minutes logged for the
  deploying, boarding and autopilot, for needs and upkeep, and for decisions on foot; the question is whether the
  six-doll descent is still a pleasure on the third contract.

Out of scope: a "fast descent" for dolls already explored (only if the playtest says the descent is a commute).

## Capabilities

### New Capabilities

- `experience`: the target feeling of each stage and the checks that hold it.

### Modified Capabilities

- `ending`: free play after the ending.

## Impact

`openspec/specs/experience`, `ending`; `tools/bots/playthrough_test.lua`, `summarize.py`; `tests/lua/ending_test.lua`;
`docs/PLAYTEST.md`, `docs/IMPROVEMENT_PLAN.md`.
