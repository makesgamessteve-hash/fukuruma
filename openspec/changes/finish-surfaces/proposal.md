# Proposal

## Why

M5 left these open: impostors for distant flora, debris from digging, time-sliced generation on the web, and the
showcase scene for light shafts. It also left two rough edges: smooth, untextured dug walls, and grainy cloud edges
without TAA. The owner asked to finish everything that is open.

## What Changes

- **Distant woods.** A third flora ring, in 64 m cells out to about 2 km. One instance stands in for a whole patch of
  trees: five four-sided cones in a 24 m clump.
- **Flora rebuilds spread over frames.** When the eye moves on, the flora grid is rebuilt 16 rows a frame in a
  coroutine while the old grid is still drawn. On the web there are no threads, so this keeps rebuilds from stalling
  a frame. A new ground or a jump still builds at once.
- **Dig debris.** Each blast throws ten rock chunks that tumble, bounce, settle and crumble away after 30 s. They are
  presentation only, with their own generator.
- **Textured dug walls.** The dug walls get the terrain's detail material.
- **Light shafts.** The stretch the star's shadow maps cover (up to 80 m) is marched on its own, in 12 steps. Light
  scatters only where the star is not shadowed, and the main march starts beyond it.
- **Fog on the ground.** Fog now lies on the ground instead of at sea level: `fk.gfx.atmosphere{fog = {base}}`, set
  from the range's ground. Weather fog on high ground had been almost invisible.
- **Clouds without TAA.** Without TAA, clouds march from fixed midpoints, so they show soft bands instead of grain.
- **Showcase.** A light-shaft showcase: a colonnade before a low sun in fog, with and without shadows.

## Capabilities

### Modified Capabilities
- `biomes-and-scatter`, `voxel-terrain`, `volumetric-clouds-and-fog`.

## Impact

- `scatter.lua`, `dig.lua`, `main.lua`. Engine: `frame.h`, `lua_gfx.c`, `gl_pipeline.c`; `atmosphere.glsl`.
- Tests: scatter, a light-shaft showcase. Goldens with fog, clouds and digs change on purpose.
