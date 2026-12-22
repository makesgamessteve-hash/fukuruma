## Why

The dolls are built from boxes and tapers in code, which limits their detail, and the Walker's legs never moved: it slid
over the ground. The owner asked to test a real model, built as CAD parts with joints, in the game before the other
seven dolls get one.

## What Changes

- **The Walker's model**: `tools/models/make_walker.py` turns its CAD parts (`tools/models/walker/`) into
  `data/models/walker.glb`: one mesh of about 43,000 triangles skinned rigidly to its joints, with panel textures, orange
  accents and lit headlights.
- **Legs that walk** (`dolls/walker_rig.lua`): diagonal pairs of feet step as far as the Walker walks, a standing foot
  stays where it is, and each foot stands on the ground under it. The hull rises 3 m onto its legs to make room for the
  steps. The joints stay inside the range in which the parts do not touch. Presentation only.
- The Walker docked in the Land Explorer is the same model. The leg columns that bodies bump into move to its feet.

Out of scope: the other dolls; the wrecked Walker of the search (still the old hull, with its lights out); feet that step
while turning on the spot; moving arms and the dock door.

## Capabilities

### New Capabilities

- `doll-models`: dolls drawn from jointed glTF models.

### Modified Capabilities

- `doll-chain`: a doll may be drawn from a model in place of its hull parts.
