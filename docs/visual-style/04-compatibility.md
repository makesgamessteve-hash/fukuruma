# 04 — Compatibility gate

Contract: `03-style-guide.md` v1.0. Result: **compatible**; no gameplay, mandatory spec, platform or hard-constraint
change is needed. Two spec deltas are additive (they tighten `visual-style` and `cockpits`), made through OpenSpec
(`complete-visual-style`).

| ID | Check | Finding | Severity | Evidence | Mitigation | Remaining risk |
|---|---|---|---|---|---|---|
| C1 | Canonical specs | `visual-style` already requires the look; `rendering` keeps PBR (cel bands modify only the diffuse ramp); `ui` text shadow kept; `accessibility` colour vision applies after everything | None | `openspec/specs/*` | — | — |
| C2 | `cockpits` "Screens wrap their text" | Its scenario allows splitting over-long words; R14 adds a hyphen | Low | `cockpit.wrap`, `cockpit_test` | Spec delta (MODIFIED) | — |
| C3 | Determinism | Natives' hut colours, creatures' colours are seeded and stored in simulation tables | High if changed in place | `settlements.of`, `ecology` species | R6: lift at mesh/draw time only | Hashes re-checked by every scenario |
| C4 | Collision | Furniture footprints come from the catalog's parts | High if reshaped | `interior.footprints` | No catalog geometry changes in this work | — |
| C5 | Engine: no-ink flag | Needs one more material bit; the G-buffer normal's 2-bit alpha has two unused values (1/3, 2/3) | Low | `gbuffer.glsl` `o_normal.a`, RGB10A2 | Encode indoor and no-ink in the same 2 bits; lighting tests `a > 0.5` (outdoors) unchanged | — |
| C6 | WebGL 2 | No new pass, no new texture; one uniform | None | — | — | — |
| C7 | Performance | Colour changes cost nothing; the flag removes ink work on flora | None (gain) | Budgets scenario | Re-run `budgets` | Device frame times still unmeasured (owner's pass) |
| C8 | Readability | Lifting earth tones lowers contrast between natives and ground | Low | `civ_talk` | Huts keep their hue; ink lines separate shapes | Check in verification |
| C9 | Danger red uniqueness (R7) | Rivals' panels `{0.42, 0.18, 0.16}` and thieves' bodies `{0.25, 0.08, 0.08}` are dark reds, close to danger | Medium | `rivals.lua`, `thieves.lua` | Gunmetal bodies with red accents only | — |
| C10 | Licences | No new external assets; generated docs image credited | None | `docs/visual-style/concepts/CREDITS.md` | — | — |
| C11 | Platforms | Desktop GL and WebGL 2 share the shaders; touch and WebXR draw the same frame | None | CI matrix | CI run after the change | — |
| C12 | Unverifiable here | Motion behaviour of ink under TAA on a GPU; device frame times | Blocked (no GPU) | Software renderer only | Headless motion check (two consecutive frames, slow pan); owner's device pass | Pending owner |

No stop condition is hit: the work stays inside presentation and the approved direction.
