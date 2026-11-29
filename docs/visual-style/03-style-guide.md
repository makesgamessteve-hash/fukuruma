# 03 — Style guide: Sleek Hard Sci-Fi (the visual contract)

**Version 1.0, 2026-11-29. Approved direction:** option 1 of `02-style-options.md`, selected by the owner on
2026-11-29 ("1 Sleek Hard Sci-Fi", plan and implement). It extends decision 20 and the `visual-style` spec; where they
differ, this guide follows them. **H** marks a hard requirement (verified, must pass); **P** a preference.

## Design tokens

World palette roles live in `data/scripts/look.lua`; HUD roles in `data/scripts/fk/ui.lua` (`ui.COLORS`). Values are
sRGB 0..1 (hex for reference). Doll accents stay in each `dolls/<doll>.lua`.

| Token | Value | Use |
|---|---|---|
| `look.HULL` | `#E6E8EB` (0.9, 0.91, 0.93) | Hulls, people's cladding, consoles |
| `look.PANEL` | `#B8BFCC` (0.72, 0.75, 0.8) | Secondary panels, legs, frames |
| `look.TRIM` | `#6B7079` (0.42, 0.44, 0.48) | Joints, trims, small dark parts (darkest large-ish role) |
| `look.GLASS` | `#33526A` (0.2, 0.32, 0.4) | Windows, visors, screens' glass |
| `look.STONE`, `look.STONE_DARK` | `#B8B3A8`, `#8F8C87` | Ruins, pylons, the guardian |
| `look.HOSTILE` | `#757080` (0.46, 0.44, 0.5) | Rivals' and thieves' gunmetal |
| `look.DANGER` | `#FF331F` (1, 0.2, 0.12) | Danger only: predators' eyes, the guardian, boarders, alarms |
| `look.GLYPH` | `#4DE6FF` (0.3, 0.9, 1) | The Makers' light: glyphs, shards |
| `look.FIRE` | `#FF8C40` (1, 0.55, 0.25) | Fires, flares, camp light |
| `look.FLOOR` | 0.3 | `look.lift(c)`: every channel lifted to at least this (keeps hue) |
| `ui.COLORS` | text `#F0F7FF`, dim `#A3B8CC`, accent `#80DBFF`, warn `#FFC252`, danger `#FF5C4D`, good `#8FFFC7`, panel `#17212F` @ 72 %, rule `#80DBFF` | Every screen |
| Doll accents | Walker `#ED8A3A` (interior livery), Land Explorer deck `#ADC28F`, Continental glow `#73CCFF`, Drop Ship red nav, Jump Ship ring `#F29940`, station teal glow, Exosuit plates `#EB8C2E` | One accent a doll |

## Rules

| ID | Category | Rule | Measure / range | Exceptions | Verification |
|---|---|---|---|---|---|
| R1 H | Rendering | Ink lines: one pixel, near side of depth steps, sharp creases within 150 m, fading out 800–3000 m; on by default; switch in Settings | `lighting.glsl ink()` | Small busy geometry (grass, shrubs) is drawn with `ink = false` | Goldens; `gfx_test`, `menu_test` |
| R2 H | Rendering | Soft cel: three soft bands of direct light | `cel()` thresholds 0–0.1, 0.3–0.42, 0.65–0.8 | Off switch | Goldens |
| R3 H | Rendering | Bloom faint; neutral grade | bloom ×0.04; archetype tints within ±5 % per channel | Lava ±5 %, an alarm's red | `post.glsl`, `archetypes.lua` |
| R4 H | Geometry | Sizes in metres and footprints unchanged | `size_m`, `interior.footprints` | — | State hashes unchanged; `interior_test` |
| R5 H | Palette | No large surface darker than `look.TRIM` luminance (≈ 0.44); smaller parts at least `look.FLOOR` lifted | sRGB channel ≥ 0.3 after lift | Glass and screens (`look.GLASS`), solar cells, insects' particles, eyes, shadows | Code review of every colour constant per family (gap analysis); goldens |
| R6 H | Palette | Seeded or stored colours are lifted at draw time, never in the simulation | `look.lift` in draw/mesh code only | — | State hashes unchanged |
| R7 H | Palette | `look.DANGER` red is reserved for danger | Only predators' eyes, the guardian, boarders, alarms, hostile accents | Nav lights (red/green), the Drop Ship's livery | Review |
| R8 P | Palette | One accent colour per doll; hostile factions gunmetal with red accents; natives in lifted earth tones | — | — | Goldens |
| R9 H | Lighting | Indoors: soft cool lamps over a bright fill; seated cabins lit by their own fill | `style.LAMPS` power 0.32, fill 0.16; cabin fill follows daylight | Alarm red, the cargo deck's amber work light | Goldens |
| R10 H | Lighting | Outdoors: bright soft sky fill | `universe.light` ambient sky ≥ 0.5 of full day | Night, space | Goldens |
| R11 P | World | Clouds white with a cool skylight fill; worlds keep their physical colour | `atmosphere.glsl` sky fill | Storms | Goldens |
| R12 H | Interface | One palette (`ui.COLORS`), glass panels with a cyan rule, corner brackets, no dark frame; text keeps its drop shadow | `fk/ui.lua`, `hud.lua` | Galaxy and system maps keep a space-dark backdrop | Goldens; `ui` spec |
| R13 H | Interface | Scan labels never cover cockpit screens' lines or the bottom hint lines | `main.lua` label placement | — | Goldens (`chain_seat_*`) |
| R14 H | Interface | Cockpit screens wrap by words; a word longer than a line breaks with a hyphen | `cockpit.wrap` | — | `cockpit_test` |
| R15 H | Readability | Colour-vision correction and palette mode still apply to the whole image | `post.glsl` | — | `gfx_test`, palette scenario |
| R16 H | Platforms | Works on Linux, Windows, macOS, Web (WebGL 2), touch, WebXR; Low tier can switch ink and cel off | CI | Device frame times: owner's pass | CI run |
| R17 P | Effects | Particles take palette roles: white steam and dust, cyan scans, amber sparks, orange fire, red danger | `feedback.lua` | — | Review |

## Intentional variation

- **Per world (biome):** the world's own physical colours (terrain, sea, sky, flora hue) and its archetype grade
  within R3. The look's palette applies to what people and Makers built, not to nature, except the lift on dark
  flora (R5).
- **Per faction:** people (white, one accent), natives (lifted earth tones), rivals and thieves (gunmetal + red),
  Makers (pale titanium, cyan light).
- **Time of day and weather:** physical; at night the fill drops (R10 exception); storms darken skies.
- **Game state:** alarms turn lamps red (R9 exception); danger music and red labels for threats.

## Anti-patterns

- Brown, bronze or near-black large surfaces; warm amber room lamps; bloom halos round lamps.
- A dark vignette or frame round the image; amber body text; navy panels behind white text.
- Lifting or recolouring values stored in the simulation (breaks hashes).
- Ink lines on grass or other pixel-sized clutter.

## Reference scenes and acceptance

Reference shots (goldens, 480×270, headless): `chain_from_range`, `fukuruma_on_foot`, `marvel_crystal_forest`,
`civ_talk` (natives), `danger_behemoth`, `style_galley`, `style_corridor`, `hangars_station`, `story_concourse`,
`ending_bridge`, `survival_clone_bay`, `living_cockpit`, `chain_seat_land_explorer`, `sensors_visor`, `menu_open`,
`nav_galaxy`, `story_title`, plus the families' own shots (ruins, outposts, rivals, boarders, secrets) listed in
`05-gap-analysis.md`. Acceptance: every hard rule passes; every applicable rubric category scores at least 2
(`references/visual-audit.md`); no critical or major finding open; state hashes and budgets unchanged; CI green.
