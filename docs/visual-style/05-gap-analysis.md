# 05 — Gap analysis

One row per affected asset family, system or document. Change types: retain, modify, create, remove. "Lift" means
`look.lift(c)` applied where the mesh is built (presentation; the stored value is unchanged). Status is updated in
`07-verification.md`.

| ID | Item | Current state | Target (rule) | Paths | Change | Depends | Method | Verification |
|---|---|---|---|---|---|---|---|---|
| G1 | World palette tokens | Colours scattered per file | One module of roles + `lift` (tokens) | `data/scripts/look.lua` (new) | create | — | Constants and `lift` | `tests/lua/look_test.lua` |
| G2 | No-ink flag | Every surface inked | `ink = false` draw option (R1) | `engine/src/gfx/frame.h`, `engine/src/gfx/gl_pipeline.c`, `engine/src/script/lua_gfx.c`, `data/shaders/gbuffer.glsl`, `data/shaders/lighting.glsl` | modify | — | Material bit in the normal's alpha (0 indoor, 1/3 indoor no ink, 2/3 outdoor no ink, 1 outdoor) | `gfx_test` (option accepted, bad type rejected); goldens |
| G3 | Grass tufts | Base `{0.18, 0.3, 0.1}`, inked, read near-black | Base lifted to `{0.3, 0.45, 0.18}`; no ink (R1, R5) | `data/scripts/scatter.lua` `grass_mesh`, draw call | modify | G2 | Constants; `ink = kind ~= "grass" and kind ~= "shrub"` | `scatter_meadow`, `marvel_crystal_forest` |
| G4 | Shrubs | Inked domes | No ink (R1) | `scatter.lua` | modify | G2 | Draw option | `scatter_meadow` |
| G5 | Trees | Cones `{0.08–0.1, 0.22–0.28, 0.1–0.12}`, trunk `{0.3, 0.2, 0.12}` | Cones `{0.16–0.2, 0.36–0.44, 0.18–0.22}`, trunk `{0.45, 0.36, 0.26}` (R5) | `scatter.lua` `tree_mesh` | modify | — | Constants | `scatter_*`, `fukuruma_on_foot` |
| G6 | Rocks | `{0.42, 0.4, 0.37}` | Retain (≥ TRIM) | `scatter.lua` | retain | — | — | — |
| G7 | Natives' huts, towers, fire pit | Seeded tans and browns `{0.2–0.8}`, pit `{0.25, 0.22, 0.2}` | Lifted (R5, R6) | `data/scripts/settlements.lua` draw | modify | G1 | `look.lift` at mesh build | `civ_talk`, `civ_tyrant`; hashes |
| G8 | Natives' bodies and legs | `{0.55, 0.4, 0.3}`, `{0.6, 0.45, 0.35}`, legs `{0.3, 0.25, 0.2}` | Lifted (R5) | `settlements.lua` | modify | G1 | `look.lift` | `civ_talk` |
| G9 | Camp fire light | `{1, 0.55, 0.25}` ×25 | `look.FIRE` ×18 (R9 soft) | `settlements.lua` | modify | G1 | Constant | `civ_talk` |
| G10 | Rivals' ships | Bodies `{0.18, 0.16, 0.2}`, `{0.14, 0.12, 0.13}`, `{0.1, 0.1, 0.1}`; panels `{0.42, 0.18, 0.16}`, `{0.3, 0.15, 0.12}` | Gunmetal `look.HOSTILE`, trim `look.TRIM`, red accents (R5, R7, R8) | `data/scripts/rivals.lua` | modify | G1 | Constants | `civ_rival` |
| G11 | Thieves (boarders) | Body `{0.25, 0.08, 0.08}` | `look.HOSTILE`; visor stays `look.DANGER` (R7) | `data/scripts/thieves.lua` | modify | G1 | Constant | `civ_boarders`, `civ_stolen_beacon` |
| G12 | Ruins, pylons, guardian | Stone `{0.42, 0.44, 0.48}`, dark `{0.2, 0.21, 0.24}` | `look.STONE`, `look.STONE_DARK`; glyphs cyan; guardian's eye red (R5, R7) | `data/scripts/artifacts.lua` | modify | G1 | Constants | `civ_ruin`, `danger_ruin_heights` |
| G13 | Outposts | Trim `{0.3, 0.32, 0.35}`, pad `{0.4, 0.4, 0.42}` | `look.TRIM`, pad `{0.58, 0.6, 0.62}`; solar cells retain; light `{1, 0.96, 0.9}` ×16 (R9) | `data/scripts/economy.lua` | modify | G1 | Constants | `progress_outpost` |
| G14 | Creatures | Seeded biome palettes (some dark) | Lifted (R5, R6); predators' eyes retain | `data/scripts/ecology.lua` mesh build; flare stick `{0.25, 0.25, 0.28}` → `look.TRIM` | modify | G1 | `look.lift(c)` | `danger_behemoth`, `civ_talk`; hashes |
| G15 | Swarms, snappers | Greens `{0.25, 0.42, 0.18}`, `{0.3, 0.45, 0.2}`; jaws dark red | Greens lifted; jaws retain (danger) | `data/scripts/dangers.lua` | modify | G1 | `look.lift` | `danger_snappers`, `danger_swarm` |
| G16 | Behemoth | Species colour (seeded) | Lifted via G14 | `ecology.lua`/`dangers.lua` | modify | G14 | — | `danger_behemoth` |
| G17 | Secrets | Cache `{0.4, 0.36, 0.28}` | Lifted; lid orange retain; shard cyan retain | `data/scripts/secrets.lua` | modify | G1 | `look.lift` | `secret_shard` |
| G18 | Marvels | Stone `{0.36, 0.34, 0.33}`, wreck hull `{0.3, 0.29, 0.31}`, city windows `{0.08, 0.08, 0.1}`, caves' mounds `{0.42, 0.38, 0.34}` | Stone lifted; the wreck in the Jump Ship's weathered white `{0.7, 0.71, 0.74}`; windows `look.GLASS`; mounds lifted | `data/scripts/marvels.lua` | modify | G1 | Constants | `marvel_*` (11) |
| G19 | The sibling's weathered dolls | Hull × 0.55–0.7 | × 0.8–0.85 (weathered, not dark) | `data/scripts/story/search.lua` | modify | — | Constant | `search_walker` |
| G20 | Cockpit word-wrap | Over-long words split bare ("CONTINENT AL") | Split with a hyphen (R14) | `data/scripts/dolls/cockpit.lua` `wrap`; `tests/lua/cockpit_test.lua` | modify | — | Code | `cockpit_test`; `chain_seat_*` |
| G21 | Style guide document | Contradicts decision 20 | Matches this contract, points to it | `docs/STYLE_GUIDE.md` | modify | — | Text | Review |
| G22 | OpenSpec | No requirement for families, flora ink, hyphens | Deltas: `visual-style` (ADDED: every family on the palette; ink where it reads), `cockpits` (MODIFIED wrap) | `openspec/changes/complete-visual-style/` | create | — | OpenSpec | `openspec validate --strict` |
| G23 | Star close-up halo (D5) | Large glare round a star seen from close | Retain: physical glare, bloom already halved (R3) | `star_view.lua` | retain | — | — | `star_sun` |
| G24 | Sandbox range (D3) | Low warm sun, orange-grid test texture, orange beacon | Retain: sandbox test stage only; the story starts at Harbour | `main.lua draw_stage`, `data/textures/test_ground.jpg` | retain | — | — | — |
| G25 | Maps' backdrop (D8) | Space-dark | Retain: space (R12 exception) | `navmap.lua` | retain | — | — | `nav_galaxy` |
| G26 | Alarm corridor | Purple-red lamps over blue fill | Retain: game-state variation (R9 exception) | `main.lua` | retain | — | — | `civ_boarders` |
| G27 | Dolls, interiors, cockpits, HUD, clouds, sky fill | Done in `add-visual-style` | Retain | — | retain | — | — | Goldens |
| G28 | The Exosuit's frame (found in the slice) | glTF material `frame` near-black metal `{0.09, 0.09, 0.1}` ×0.9: the chest is a black slab in every on-foot view | Panel grey, linear `{0.42, 0.45, 0.52}`, metalness 0.4 (R5) | `tools/models/make_models.py` → `data/models/exosuit.glb` (regenerated; the generator reproduces the old file byte for byte) | modify | — | Generator constant | `fukuruma_on_foot`, `first_person_drone`, `story_concourse` (crews) |
| G29 | Far trees and woods impostors (found in the slice) | Dark greens `{0.07–0.12, 0.2–0.3, 0.09–0.13}`: black pyramids in fields | The trees' lifted greens (R5) | `scatter.lua` `far_tree_mesh`, `wood_mesh` | modify | — | Constants | `views_walker_drone`, `scatter_*` |

Not applicable: Motion (no timing changes), Camera (unchanged), Pipeline/asset import (no external assets),
Typography (one font kept). Unaffected and verified unchanged: sizes, footprints, simulation hashes.
