# Proposal

## Why

The owner asked for one look across the whole game: slick spaceships, big stations and space exploration, for science
fiction and anime science fiction fans alike. They did not like the dark colours, and found most lights too bright.
Their choices (decision 20): **sleek hard sci-fi** (white and grey like real spacecraft, subtle colour, functional
detail), **thin ink outlines and soft cel shading** (switchable), **keep the pixels, drop the dark frame**, and
**everything at once**. This replaces the moody, dark interiors of decision 19 (the structure stays the Makers').

## What Changes

- **Rendering**: thin ink outlines (one pixel on the near side of a depth step, and at sharp creases close by, fading
  with distance) and soft cel shading (the sun and lamps light in three soft bands), both on by default and switchable
  in the graphics menu. Half the bloom.
- **Palette**: white and light grey hulls with one accent each; pale Maker shells, titanium arches, light cladding,
  floors and furniture; light hangars; pale consoles with blue glass screens; neutral grading (less orange).
- **Light**: softer, cool-white lamps with a brighter fill indoors; a seated cabin is lit by its own fill, which follows
  the daylight outside so it reads as bright as the view.
- **HUD**: one palette for every screen (white text, cyan accents, amber warnings, red danger), glass panels with a
  thin cyan rule, the visor's corner brackets instead of the dark frame (the turning vignette stays a comfort option),
  scan labels kept off the cockpit screens and the hint lines.

## Capabilities

### New Capabilities
- `visual-style`: the common look, the ink lines and cel shading, the soft light, the HUD's palette.

### Modified Capabilities
- `effects`: the visor shows corner brackets, not a dark frame.
- `graphics-settings`: the menu switches the ink outlines and the cel shading.

## Impact

- Engine: `gfx/frame.h`, `gfx/frame.c`, `gfx/gl_pipeline.c`, `script/lua_gfx.c` (two settings, two shader defines).
- Shaders: `lighting.glsl` (ink, cel), `post.glsl` (bloom), `gbuffer.glsl` (lighter interior patterns).
- Scripts: `fk/ui.lua` (palette, panels), `hud.lua`, `main.lua`, `dialogue.lua`, `ship_ai.lua`, `title.lua`,
  `navmap.lua`, `menu.lua`, `settings/graphics.lua`, `archetypes.lua`, `interior/style.lua`, `interior/rooms.lua`,
  `dolls/*.lua`.
- Every golden image is re-recorded on purpose.
