# 01 — Discovery and baseline

Skill: `game-visual-style` (`.claude/skills/game-visual-style`). Baseline commit: `1aa6364` (2026-11-29), right after
the owner's "sleek hard sci-fi" pass (decision 20, OpenSpec `add-visual-style`, archived). Requirements marked
*(inferred)* come from the code, not from a document.

## 1. Sources

| Source | What it fixes for the look |
|---|---|
| `AGENTS.md` (project rules) | Engine/game split; content beside the binary; WebGL 2 baseline (no compute, geometry or tessellation shaders); quality presets; content keeps PBR materials, shadows and effects to the standard; presentation never changes simulation state; every player action has a feedback bundle; goldens change only on purpose; licences (code MIT, art CC BY 4.0, ElevenLabs audio ships only with the game); every change builds and passes on Linux, Windows, macOS and Web, WebXR and touch where relevant. |
| `docs/CONCEPT.md` §6 "Look and Feel", decisions 9, 11, 19, 20 | Only the resolution is retro (480×270 default, sharp upscale); modern light underneath. Detail levels Low/Medium/High/Ultra/Custom. Interiors are people's fittings in a Maker shell (19). **Decision 20 (current):** sleek hard sci-fi for science fiction and anime science fiction fans; white and grey, subtle colour, functional detail; thin ink outlines and soft cel shading, switchable; keep the pixels, drop the dark frame; no dark colours; soft, not glaring, lamps. |
| `docs/STYLE_GUIDE.md` | Look, sound, voice, accessibility rules. **Partly stale** since decision 20 (see §6). |
| `docs/ART_REPLACEMENT.md` | Where each piece of art is made and how to replace it; sizes stay in metres; presentation stays separate; CREDITS.md next to new art. |
| `docs/PERFORMANCE.md`, `tests/game/budgets.lua` | Draw/triangle budgets (400 draws, 600k triangles; descent 700 draws, 1.6M); device frame-time targets (desktop High 60 fps, browser Medium 60, phone Low 30, WebXR Medium per eye). |
| OpenSpec canonical specs (`openspec/specs/`, 69) | Visual ones read in full: `visual-style` (one look; ink lines and soft cel shading; soft light; one HUD), `rendering` (internal resolution and sharp upscale, PBR lighting, star shadows, AO, overlay, LDR fallback, TAA, palette mode, depth slices, indoor surfaces, lamp shadows, fog volumes), `graphics-settings`, `effects` (particles, feedback bundles, shake, hit-pause, comfort settings, visor HUD), `ui` (pixel text; **text has a dark drop shadow**), `accessibility` (rebinding, **colour vision correction**), `cockpits`, `vessel-interiors` (interior style, **furniture is solid**), `planet-rendering`, `star-rendering`, `atmospheric-scattering`, `volumetric-clouds-and-fog`, `water`, `weather`, `terrain-materials`, `touch-controls`, `webxr`. |
| Active OpenSpec changes | `add-performance-budgets` only (the owner's device pass). No visual change is open. |

## 2. Gameplay invariants (must not change without the owner's approval)

- **Sizes in metres.** Dolls nest by size; sensors resolve by size (`dolls/*.lua size_m`, `sensors.lua`).
- **Walkable space and collision.** Interior layouts (`interior.lua`) are the walkable space. **Furniture collision is
  derived from the room catalog's visual parts** (`interior.footprints` over `interior/rooms.lua` parts →
  `layout.solid`). Visual and physical geometry are *not* separated for furniture: reshaping a catalog part moves a
  wall the Commander bumps into. Colours, materials and parts added through `interior/style.lua` (not footprinted)
  are safe.
- **Determinism and simulation.** No visual code may change simulation state; state hashes in scenarios (physics,
  simulation, navigation, living, hangars, budgets…) must stay the same. Hazards added per world change hashes.
- **Interaction semantics.** Fixtures, the use command (F), hints, dialogue options (max 4), cockpit screens' content,
  sensors' labels.
- **Saves and strings.** Save format, string tables (`strings/en.lua`).
- **Accessibility.** Rebinding, colour vision matrices, comfort options (shake, flashes, rumble, head bob, FOV,
  turning vignette), text drop shadow, ink/cel switches.
- **Feedback bundles.** 66 bundles in `feedback.lua` (sound, particles, light, camera, rumble) stay one per action.

## 3. Visual inventory

| Category | Elements | Paths |
|---|---|---|
| Rendering | Deferred G-buffer (base, normal, emission, depth); shadows (cascades, point-light cubes); SSAO; lighting with **ink lines + 3-band cel** (`#define OUTLINES/CEL`); atmosphere, clouds, water; TAA; HDR luminance, auto exposure, bloom (×0.04); post (ACES, tint/saturation/contrast, colour-vision matrix, sRGB, Bayer dither, 64-colour palette mode); supersample blit; overlay sprites/text | `engine/src/gfx/gl_pipeline.c`, `data/shaders/*.glsl` (16), `engine/src/gfx/frame.h` |
| Geometry | Procedural hard-surface hulls from parts (box, taper, lathe, strut, torus, ball, greebles, legs) | `dolls/hull.lua`, `dolls/*.lua` (walker, land_explorer, continental_explorer, drop_ship, jump_ship, space_station, harbour, exosuit) |
| Geometry (models) | `exosuit.glb` (skinned, the player's suit and Harbour's crews), `showcase_materials.glb` | `data/models/` + `CREDITS.md` |
| World | Archetypes terran, ocean, super_earth, eyeball, desert, lava, ice, glacier (+ gas giants etc. from space); voxel terrain with layered materials; flora scatter and impostors; rivers, lakes, sea; sky, atmospheric scattering, volumetric clouds; weather (rain, snow, sandstorm, lightning); day/night; 11 ground marvels; ruins; settlements | `archetypes.lua`, `terrain.lua`, `scatter.lua`, `planet_view.lua`, `universe.lua`, `weather.lua`, `marvels.lua`, `artifacts.lua`, `settlements.lua`, `gen/*.lua` |
| Architecture | 16 room types, corridors, doorways (nested arches), hangars (kind 15), lifts, windows, Harbour concourse, the Makers' bridge, big bridges | `interior.lua`, `interior/style.lua`, `interior/rooms.lua`, `dolls/bridges.lua`, `gbuffer.glsl` kinds 1–15 |
| Characters | The Commander (first person; the suit seen in the drone view), Harbour crews (tinted suits), natives, creatures (procedural legs, skinned), rivals, thieves/boarders, the sibling | `crowds.lua`, `settlements.lua`, `ecology.lua`, `rivals.lua`, `thieves.lua`, `story/search.lua`, `story/ending.lua` |
| Objects | Crates, tools, furniture, keepsakes, pictures, ruins' pylons, outposts, caches/shards/notes, dig debris | `interior/*.lua`, `economy.lua`, `secrets.lua`, `dig.lua`, `artifacts.lua` |
| Lighting | Star(s) with cascaded shadows; sky/ground hemisphere fill (brightened in decision 20); indoor fill (style.LAMPS); room lamps per room; hangar and berth floodlights; cabin fill; emissive glows; fog volumes | `main.lua` (draw_sky, interior lights), `universe.lua light()`, `interior/style.lua`, `interior/rooms.lua` |
| Motion | Head bob, seat rig sway, creature gaits, ragdolls, tweens, hit-pause, camera shake | `fk/anim.lua`, `feel` in `main.lua`, `effects` spec |
| Effects | 66 feedback bundles (particles, light flashes, shake, rumble); fire; weather particles; motes per archetype; jump streaks and flash | `feedback.lua`, `fire.lua`, `archetypes.lua`, `main.lua` |
| Camera | First person always (helmet, seat), drone outside view, WebXR stereo; FOV 60–90 | `main.lua`, `effects` spec, `webxr` spec |
| Interface | Visor HUD (compass, speed, scan, corner brackets), scan labels, suit lines, hints, journal, toasts, ship AI, dialogue, title, settings menu, galaxy and system maps, cockpit screens, lore reader, craft and sites menus, touch controls, perf overlay; palette `fk/ui.lua COLORS`, `ui.panel` | `hud.lua`, `main.lua`, `fk/ui.lua`, `menu.lua`, `navmap.lua`, `dialogue.lua`, `ship_ai.lua`, `title.lua`, `dolls/cockpit.lua`, `touch_view.lua`, `data/fonts/font8x8.png` |
| Readability | Danger red, cyan information, amber warnings; predators' red eyes; text drop shadow; colour-vision matrices | `fk/ui.lua`, `settings/comfort.lua`, `post.glsl` |
| Pipeline | Procedural parts and shader patterns; one font atlas; one ground texture; two glTF models; ElevenLabs audio | `data/`, `tools/audio/`, `LICENSE-ASSETS.md`, `CREDITS.md` files |
| Platforms | Linux, Windows, macOS (desktop GL), Web (WebGL 2, Emscripten), touch, WebXR; Low/Medium/High/Ultra/Custom; LDR fallback; palette mode | `CMakePresets.json`, `web/shell.html`, `settings/graphics.lua` |

## 4. Baseline evidence

- **Screenshots:** 178 golden images in `tests/golden/` (480×270, re-recorded at `7c647d4`/`1aa6364`), rendered by
  `fukuruma --headless --scenario tests/game/<name>.lua` (SDL offscreen driver, Mesa software GL in this container).
  Contact sheets of 36 representative shots, before and after decision 20: `build/look/before-after-{1..4}.png`
  (not committed; regenerate with `montage` from the goldens).
- **Representative reference shots** (used for the options' comparisons): gameplay `chain_from_range`,
  `fukuruma_on_foot`, `marvel_crystal_forest`, `danger_behemoth`; interior `style_galley`, `style_corridor`,
  `hangars_station`, `story_concourse`; character `views_walker_drone`, `first_person_drone`, `civ_talk`; UI
  `sensors_visor`, `chain_seat_land_explorer`, `menu_open`, `nav_galaxy`, `story_title`.
- **Tests:** CI run 118 green on every target (Linux with coverage, Windows, macOS, Web/Playwright). Locally: 284 Lua
  tests pass; 53 native game scenarios pass; `touch` needs a browser tap (passes only in the Playwright suite).
- **Performance (deterministic counts, Ultra's lights):** range on foot 52 draws / 80k tris; Jump Ship corridor 153 /
  122k; station hangar 85 / 100k; biotope 134 / 117k; Continental Explorer controls 69 / 110k. Budget 400 / 600k.
- **Frame times, memory, loading: blocked here** (no GPU in the container; software renderer). The device pass is the
  owner's (`add-performance-budgets`). The ink pass adds 4 depth and 2 normal samples per lit pixel: unmeasured on
  devices.

## 5. Constraints

- WebGL 2 baseline: fragment passes and transform feedback only; every effect must scale through the presets and
  have an off switch where costly.
- The internal resolution is the style's frame: 8-pixel font, 1-pixel lines, at most a few hundred pixels across.
- Procedural content: there are no texture artists or model libraries in the pipeline; new art is code (parts,
  shader patterns) or CC BY 4.0 / CC0 assets with credits. No image-generation tool is available in this
  environment.
- Accessibility features must keep working: colour-vision correction runs on the final image; palette mode quantises
  it; text keeps its drop shadow.

## 6. Uncertainties, gaps and known defects at baseline

| ID | Finding | Severity |
|---|---|---|
| D1 | `docs/STYLE_GUIDE.md` contradicts decision 20 ("menus on a dark panel", "amber is what you can do", "a dark trim") | Major (stale source of truth) |
| D2 | Content outside the last pass keeps the old palette: natives' huts and clothes (orange/brown), rivals' ships (near-black and violet), thieves (dark red), ruins (dark grey), outposts, creatures' earthy colours | Major (inconsistent families) |
| D3 | The sandbox range (`?sandbox`, most goldens) is a low warm sun, an orange-grid test texture and an orange beacon; the story starts at Harbour instead | Minor (sandbox only) |
| D4 | Cockpit screens split words at narrow widths ("CONTINENT AL") | Minor (readability) |
| D5 | A star seen up close blooms into a large halo (`star_sun`) | Minor |
| D6 | Ink lines and cel bands unverified in motion (TAA shimmer) and on devices (cost) | Unverified |
| D7 | Sizes, footprints and hashes: furniture collision follows the catalog's visual parts (see §2) | Constraint |
| D8 | The galaxy and system maps use a near-black backdrop (space): conflicts only if "no dark colours" covers maps | Open question |
