# 06 — Implementation plan

OpenSpec change: `complete-visual-style` (proposal, tasks, spec deltas for `visual-style` and `cockpits`). Order:
shared foundations, a vertical slice, full coverage, verification. Rollback for every task: `git revert` of its
commit (all changes are presentation; no save or state migration).

```
M1 foundations: T1 tokens ─┬─> M2 slice: T3 flora, T4 natives ─> gate S ─> M3 coverage: T5..T10 ─> M4 verify: T11..T13
                T2 no-ink ─┘
```

| ID | Rules | Files | Edits | Depends | Effort | Risk | Acceptance | Tests | Evidence |
|---|---|---|---|---|---|---|---|---|---|
| T1 | R5, R6, R7 | `data/scripts/look.lua` (new), `tests/lua/look_test.lua` (new) | Roles from the guide; `look.lift(c, floor)` | — | S | Low | Lift keeps hue, floors channels, leaves light colours nearly unchanged | `fukuruma --test tests/lua` | — |
| T2 | R1 | `frame.h` (`no_ink`), `gl_pipeline.c` (`u_no_ink`), `lua_gfx.c` (`ink` option), `gbuffer.glsl` (normal alpha), `lighting.glsl` (skip ink where flagged or where a neighbour is flagged for creases) | Engine flag | — | M | Medium (G-buffer bits) | Indoor/outdoor unchanged; flagged surfaces get no lines | `gfx_test` (option), all scenarios | Goldens |
| T3 | R1, R5 | `scatter.lua` | Grass and shrubs `ink = false`; grass, tree colours lifted | T2 | S | Low | Meadows read green, no black tufts | `scatter`, `marvels` | `scatter_meadow`, `marvel_crystal_forest` |
| T4 | R5, R6, R9 | `settlements.lua` | Lift huts, pit, bodies, legs; fire light `look.FIRE` ×18 | T1 | S | Low (hashes) | Same state hash; lighter village | `civilisations` | `civ_talk`, `civ_tyrant` |
| S | — | — | **Slice gate:** build, Lua tests, `scatter`, `civilisations`, `marvels`; inspect against the guide | T1–T4 | — | — | All pass; reference shots conform | — | Shots in `07-verification.md` |
| T5 | R5, R7, R8 | `rivals.lua`, `thieves.lua` | Gunmetal bodies, trim, red accents | T1 | S | Low | Hostiles read as one faction family; red only as accent | `civilisations` | `civ_rival`, `civ_boarders` |
| T6 | R5 | `artifacts.lua` | `look.STONE`, `look.STONE_DARK` | T1 | S | Low | Pale ruins with cyan glyphs | `civilisations`, `dangers` | `civ_ruin`, `danger_ruin_heights` |
| T7 | R5, R9 | `economy.lua` | Trim, pad, soft light | T1 | S | Low | — | `progression` | `progress_outpost` |
| T8 | R5, R6 | `ecology.lua`, `dangers.lua`, `secrets.lua` | Lift creatures, swarms, snappers' bodies, caches; flare stick trim | T1 | S | Low (hashes) | Same hashes | `dangers`, `secrets`, `civilisations` | `danger_*`, `secret_shard` |
| T9 | R5 | `marvels.lua`, `story/search.lua` | Stone lifted, wreck white, windows glass, mounds lifted; sibling's dolls less dark | T1 | S | Low | — | `marvels`, `search` | `marvel_*`, `search_walker` |
| T10 | R14 | `dolls/cockpit.lua`, `tests/lua/cockpit_test.lua` | Hyphen on split words | — | S | Low | "CONTINENTAL" at 9 letters → "CONTINEN-", "TAL" | `cockpit_test` | `chain_seat_*` |
| T11 | — | `docs/STYLE_GUIDE.md` | Look and visor sections match the contract | — | S | Low | No contradiction with decision 20 | Review | — |
| T12 | All | `tests/golden/*` | Re-record every scenario on purpose; review sheets | T1–T10 | M | Medium | Every scenario passes; hashes unchanged | All game scenarios, `tools/qa.sh` | Sheets in `07-verification.md` |
| T13 | R16 | CI | Push; CI green on Linux, Windows, macOS, Web; archive the change | T12 | — | Low | Green run | CI | Run link |

Stop conditions: a state hash changes (a lift reached the simulation), a budget fails, or a hard rule cannot be met
without changing gameplay or a mandatory spec — then stop and report.
