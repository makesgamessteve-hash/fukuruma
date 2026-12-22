## Why

The owner tested the Walker's CAD model in the game and asked for the other dolls the same way. They were still built from
boxes and tapers in code.

## What Changes

- **Seven models**: the Exosuit, Land Explorer, Continental Explorer, Drop Ship, Space Station, Jump Ship and Harbour, each
  designed as CAD parts (`tools/models/<doll>/`) and turned into `data/models/<doll>.glb` by `tools/models/make_dolls.py`.
- **One rig for all** (`dolls/rig.lua`, was the Walker's): six-legged gait for the Land Explorer (three feet down at a
  time), the Space Station's rings and command arm fold on their bone, every bridge hides from its own seat.
- The Exosuit keeps its joints and clips; only its shape is new.
- Folded stations in the Jump Ship's racks use a plainer model, as twenty are drawn at once.
- Engine: a model can be drawn with its back faces culled (a hull seen from within), `pose:scale` takes a scale per axis.

The Lua hull lists stay: the seats, bays, legs' columns, nesting tests and the wrecks on the ground use them.

Out of scope: detail levels by distance; the wrecks and marvels built from the old hulls; moving doors, cranes and engines.

## Capabilities

### Modified Capabilities

- `doll-models`: from the Walker to every doll.
