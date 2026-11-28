# Proposal

## Why

M10 left these open: skinned creature meshes and ragdolls, biome ecology tables, a sidearm and shields, and lava and
toxic-gas volumes drawn as fog. The owner asked to finish everything open.

## What Changes

- **Skinned creatures.**
  - `fk.gfx.mesh{joints}` gives each vertex a bone, and `fk.gfx.draw{bones}` poses them.
  - A creature is one skinned mesh: the body and a bone per leg, swinging about its hip.
- **Ragdolls.** A dead creature rolls onto its side under gravity, bounces to rest, and its legs swing loose on damped
  springs until they settle. Presentation only. Its eyes go out.
- **Biome ecology tables.** `ecology/biomes.lua` gives, per world class, each role's body plan: size, legs, palette,
  neck and tail. There are plans for terran, ocean, desert, ice and super-Earth worlds; other classes use terran, and
  mods can change them.
- **Sidearm** (Z, the right trigger, FIRE).
  - A bolt along the look hits the nearest creature within 40 m and 0.8 m of the line.
  - Three hits kill, and each shot costs 2 % of the suit's power.
  - A hit predator charges, a hit grazer is alerted, and a dead predator can be sampled.
- **Shield** (Y, the left trigger, SHIELD). It turns on and off, takes 70 % of all harm, and drains power over two
  minutes. When the power is spent, it drops.
- **Feedback.** New bundles for the shot (an aimed bolt), hit, kill, shield and shield hit, with four new sounds. Bundle
  particles can now be aimed.
- **Gas and heat as fog.** Up to four local fog volumes a frame (`fk.gfx.volume`), drawn in the lighting pass:
  - yellow-green gas lying low in toxic zones;
  - glowing orange haze over vents.
- **Controls.** Both new actions can be rebound; the README lists them.

## Capabilities

### Modified Capabilities
- `ecology`, `exosuit-survival`, `rendering`.

## Impact

- Engine: `lua_gfx.c` (joints, bones, volumes), `frame.h/c`, `gl_pipeline.c`, `lighting.glsl`.
- Lua: `ecology.lua`, `ecology/biomes.lua`, `survival.lua`, `environment.lua`, `economy.lua`, `feedback.lua`,
  `fk/feel.lua`, `fk/actions.lua` (triggers as buttons), `settings/controls.lua`, `main.lua`.
- Tests: survival Lua tests and the survival scenario (sidearm, ragdoll, shield). Hashes and goldens change on purpose.
