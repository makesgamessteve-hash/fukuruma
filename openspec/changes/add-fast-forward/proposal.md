## Why

The descent is a chain of autopilot legs (Drop Ship to Explorer to the ground and back). The owner asked for a way through
them without waiting: a fast-forward button, and a skip to the autopilot's arrival (options 1 and 2 of the discussion
after phase F of `docs/IMPROVEMENT_PLAN.md`).

## What Changes

- **The engine runs `fk.sim.speed` ticks per tick due** (default 1). In a window, a frame stops adding ticks beyond the ones
  real time needs once it has spent its budget (12 ms), so a slow machine fast-forwards slower instead of stuttering. The
  simulation is the same tick by tick, so saves, determinism and the state hash do not change.
- **Fast-forward** (`warp.lua`, key U, a touch button): 1×, 2×, 4×, only while the doll the Commander sits in flies on
  autopilot, and only in single player.
- **Skip to arrival** (key J, a touch button): 16× with the view dimmed and "SKIPPING TO THE <doll>" until the autopilot
  arrives or something needs the Commander.
- **Back to 1× on anything that needs the Commander:** arrival, a hazard stop, a slope too steep, an alert, a breach, a theft, a
  raid, boarders, a hit, a hail, a story beat, a new need warning, the autopilot ending, or a co-op link.
- **A feedback bundle** for changing speed (a click, a nudge in the sticks).

Out of scope: a fast descent that skips legs already flown; fast-forward on foot or on the tram; fast-forward in co-op.

## Capabilities

### New Capabilities

- `fast-forward`: fast-forward and skip to arrival during autopilot.

### Modified Capabilities

- `simulation`: each tick due runs `fk.sim.speed` ticks.
