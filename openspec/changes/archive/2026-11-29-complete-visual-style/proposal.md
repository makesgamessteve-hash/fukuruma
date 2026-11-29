# Proposal

## Why

The owner installed the `game-visual-style` skill and, from its five directions, chose **Sleek Hard Sci-Fi**, plan and
implement (2026-11-29). The skill's discovery (`docs/visual-style/01-discovery.md`) found the families the first pass
missed: near-black grass tufts with an ink line each, dark ruins, a brown Jump Ship wreck, dark rivals and boarders,
earthy natives and creatures, and screens that split words without a hyphen.

## What Changes

- **Palette roles** in one module (`look.lua`) and `look.lift`, applied where meshes are built, never to simulation
  values: natives, creatures, swarms, snappers, caches, marvels lifted; rivals and thieves gunmetal with red accents;
  ruins pale stone; outposts and the sibling's dolls lighter; the Exosuit's frame panel grey (regenerated model);
  far trees and woods in the trees' lifted greens.
- **Ink where it reads:** a draw option `ink = false` (one G-buffer bit) for grass and shrubs; their colours lifted.
- **Screens:** a word too long for a line breaks with a hyphen.
- **Docs:** the visual contract and its record in `docs/visual-style/`; `docs/STYLE_GUIDE.md` brought in line.

## Capabilities

### Modified Capabilities
- `visual-style`: every content family on the palette; ink only where it reads.
- `cockpits`: hyphenated breaks on screens.

## Impact

- Engine: `gfx/frame.h`, `gfx/gl_pipeline.c`, `script/lua_gfx.c`; shaders `gbuffer.glsl`, `lighting.glsl`.
- Scripts: `look.lua` (new), `scatter.lua`, `settlements.lua`, `rivals.lua`, `thieves.lua`, `artifacts.lua`,
  `economy.lua`, `ecology.lua`, `dangers.lua`, `secrets.lua`, `marvels.lua`, `story/search.lua`, `dolls/cockpit.lua`.
- Model: `tools/models/make_models.py` → `data/models/exosuit.glb`.
- Tests: `look_test.lua` (new), `gfx_test.lua`, `cockpit_test.lua`; every golden re-recorded on purpose; state hashes
  unchanged.
