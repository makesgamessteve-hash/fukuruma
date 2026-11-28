# Proposal

## Why

The owner: the interiors look sterile. They want point lights, shadows and textures inside the dolls.

## What Changes

- **Lamp shadows.** Point lights can cast shadows.
  - A shadowed lamp renders a cube of six 90-degree depth views into a depth texture array. WebGL 2 has no cube depth
    compare, so this uses six layers.
  - The lighting pass picks the cube face from the light direction and filters four taps.
  - Only meshes whose bounds reach the lamp are drawn for it. Mesh bounds are new.
  - The graphics level sets how many lamps cast shadows: Low none, Medium 1, High 2, Ultra 4. The menu gains a "Lamp
    shadows" row.
- **Lamps per room.** Every room type lists its own lamps, each with a colour, intensity, radius and whether it may cast
  shadows. For example:
  - the galley: warm over the table;
  - the quarters: reading lights;
  - the med bay: clinical lights over the beds;
  - the engine room: a warm work lamp and the reactor's cyan;
  - the biotope: grow lights.
  - The corridor has a lamp every 8 m. The nearest lamps are drawn, and the nearest of them cast shadows.
- **Indoor ambient.** Inside dolls, a dim warm ambient replaces the sky's blue fill, so the lamps set the mood.
  - It is set through `fk.gfx.ambient{indoor, indoor_intensity}`.
  - Lamps are treated as about 0.3 m across, so no blown-out spot appears where a lamp sits near a surface.
- **Surface textures.** Indoor surfaces get patterns made in the G-buffer shader, chosen by a surface kind in the
  mesh's u coordinate:
  - floor plates with seams and diamond treads;
  - wall panels with rivets, a skirting and grime low down;
  - ceiling panels with vents;
  - brushed, worn furniture.
  - Seams and rivets bump the normal through screen-space derivatives, and fade where they would alias.
  - The patterns are procedural, so no texture images ship and the low internal resolution keeps them crisp.

## Capabilities

### Modified Capabilities
- `rendering`: point-light shadows, indoor ambient, interior surface patterns.
- `graphics-settings`: lamp shadows per level.
- `vessel-interiors`: lamps per room type.

## Impact

- Engine: `frame.h/c`, `gfx.h`, `gl_gfx.c` (mesh bounds), `gl_pipeline.c`, `lua_gfx.c`. Shaders: `lighting.glsl`,
  `gbuffer.glsl`.
- Lua: `interior.lua`, `interior/rooms.lua`, `main.lua`, `settings/graphics.lua`, `menu.lua`.
- Tests: settings validation, menu, living, graphics menu. Interior and hangar goldens change on purpose.
