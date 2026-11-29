# 07 — Verification

Guide: `03-style-guide.md` v1.0. Change: `complete-visual-style`. Platform of the evidence: Linux, headless (SDL
offscreen, Mesa software GL), 480×270, default settings (High level's tiers as configured by each scenario), fixed seeds
and scripted cameras (`tests/game/*.lua`). Every capture below is an actual game capture (`tests/golden/<name>.png`),
not a concept image. Vision review of the captures was done directly.

## Tests

| Check | Result |
|---|---|
| Lua unit tests (`fukuruma --test tests/lua`) | 287 passed, 0 failed (new: `look_test` ×2, hyphen test; `gfx_test` covers `ink`) |
| Game scenarios (native), every golden re-recorded on purpose | 52 of 52 passed; `touch` runs only in the browser suite (CI) |
| State hashes: 9 printed hashes compared with the pre-change data (commit `3bf495c`) on the same binary | 9 of 9 identical (budgets, civilisations, decks, hangars, interiors, living, progression, sensors, survival); 5 more scenarios assert recorded hashes and passed (navigation, orbits, physics, simulation, systems) |
| Performance budgets (deterministic counts) | Unchanged: range 52 draws / 80k tris; corridor 153 / 122k; hangar 85 / 100k; biotope 134 / 117k; controls 69 / 110k (budget 400 / 600k) |
| `tools/qa.sh` (build, unit, Lua, quick scenarios, change scenarios) | Pass (before the push of `6433235`) |
| CI (Linux with coverage gates, Windows, macOS, Web/Playwright) | Pass: run 121, https://github.com/makesgamessteve-hash/fukuruma/actions/runs/46291400084 (includes the browser-only `touch` scenario) |
| Motion check: ink under TAA (scratch scenario, not committed) | Still camera, consecutive frames: 3,719 changed pixels with ink vs 2,057 without (of 129,600). Slow pan (≈ 0.7 px/frame): 17,076 vs 5,412. The extra change sits on strong edges (the crate's top, the Walker's legs): a minor shimmer, measured in software only |
| Frame times, memory, loading on devices | **Blocked here** (no GPU); the owner's device pass (`add-performance-budgets`) |

## Rubric (0 absent/broken, 1 inconsistent, 2 compliant with minor issues, 3 fully conforms in the samples)

| Category | Score | Evidence (captures) | Notes |
|---|---|---|---|
| Rendering | 2 | `chain_from_range`, `marvel_crystal_forest`, `scatter_meadow` | Ink and cel as specified; grass and shrubs without ink. Minor: TAA shimmer on strong edges (F1) |
| Geometry | 3 | `views_walker_drone`, `first_person_drone` | Unchanged sizes and footprints (hashes) |
| World | 2 | `scatter_meadow`, `scatter_dry`, `clouds_midday`, `water_shore`, `marvel_*` | Meadows green, no black clutter; clouds white. Minor: the sandbox range keeps its warm test lighting (G24, exception) |
| Architecture | 3 | `style_*`, `hangars_station`, `story_concourse`, `ending_bridge`, `civ_ruin`, `marvel_city_ruins` | Pale shells, stone and cladding |
| Characters | 2 | `first_person_drone`, `story_concourse`, `civ_talk`, `danger_behemoth`, `search_walker` | Suit frame panel grey; natives lifted. Minor: backlit creatures and the sibling's Walker read dark in silhouette against a low sun (physical) |
| Objects | 3 | `progress_outpost`, `secret_shard`, `marvel_jump_ship_wreck`, `style_galley` | |
| Lighting | 2 | `style_galley`, `survival_clone_bay`, `living_cockpit` | Soft cool lamps, bright fill. Minor: a star seen from close keeps a large glare (G23, retained) |
| Motion | N/A | — | No timing changed |
| Effects | 2 | `danger_swarm`, `civ_tyrant` | Palette roles hold; swarm particles stay dark (small detail exception) |
| Camera | N/A | — | Unchanged |
| Interface | 2 | `sensors_visor`, `menu_open`, `nav_galaxy`, `story_title`, `chain_seat_*`, `civ_talk` | One palette, panels, brackets; labels off the screens; hyphens. Minor: the Jump Ship's narrow screens break short words ("ALTITU-DE") (F2) |
| Readability | 3 | `danger_snappers`, `civ_ruin`, `civ_boarders` | Red kept for danger; hostiles gunmetal with red accents; text shadow kept |
| Pipeline | 3 | `tools/models/make_models.py` | The suit regenerated from its generator (reproducible); credits unchanged (same generator, same licence) |
| Platforms | 2 | CI run 121 (Linux, Windows, macOS, Web) | Desktop GL and WebGL 2 share the shaders; device frame times unmeasured (blocked) |

## Hard rules

| Rule | Verdict | Evidence |
|---|---|---|
| R1 ink, R2 cel, R3 bloom/grade | Pass | Shaders; `gfx_test`, `menu_test`; captures above |
| R4 sizes and footprints | Pass | Hashes identical |
| R5 no large dark surfaces | Pass | Families' captures (sheet in this file's evidence list); exceptions as listed in the guide |
| R6 lift at draw time only | Pass | Hashes identical (civilisations, survival, sensors cover natives, creatures, dangers) |
| R7 red for danger | Pass | Rivals' and thieves' bodies gunmetal; red only on visors, eyes, accents, alarms |
| R9 indoor light, R10 outdoor fill | Pass | `style_*`, `living_cockpit`, `chain_from_range` |
| R12 HUD | Pass | `sensors_visor`, `menu_open`; text shadow (`ui` spec) kept |
| R13 labels off screens | Pass | `chain_seat_continental_explorer`, `chain_seat_land_explorer` |
| R14 hyphens | Pass | `cockpit_test`; `chain_seat_*`, `travel_jump_ship_bridge` |
| R15 colour vision, palette mode | Pass | Post-process order unchanged; `gfx_test`, palette goldens |
| R16 platforms | Pass | CI run 121; device frame times are still the owner's pass (F5) |

## Findings

| ID | Severity | Finding | Rule | Corrective task | Retest |
|---|---|---|---|---|---|
| F1 | Minor | Ink lines shimmer slightly on strong edges under TAA (software renderer) | R1 | None now; check on devices; options: softer ink ramp, or SSAA tier | Owner's device pass |
| F2 | Minor | Narrow Jump Ship screens hyphenate short words | R14 | Optional: shorter screen texts for narrow screens | — |
| F3 | Minor | Backlit creatures and dolls read dark against a low sun | R5 (physical, allowed) | None | — |
| F4 | Minor | The sandbox range keeps its warm test lighting and orange-grid texture | G24 exception | None (the story starts at Harbour) | — |
| F5 | Blocked | Device frame times and memory | R16 | Owner's device pass | — |

No critical or major finding is open. Every applicable category scores 2 or more. The visual gate (artistic approval)
stays with the owner.

## Gap analysis status

G1–G22, G28, G29: done. G23–G27: retained by design (exceptions in the guide). See `05-gap-analysis.md`.
