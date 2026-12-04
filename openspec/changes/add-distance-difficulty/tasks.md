## 1. The tier

- [x] 1.1 `universe.tier(star)` and `universe.tier_here()`: bands from the distance to Harbour's star
- [x] 1.2 Tests: `contracts_test` (Harbour's star, the band edges)

## 2. Worlds by tier

- [x] 2.1 `dangers.DENSITY` and `ecology.PACKS`: counts by the tier of the system's star
- [x] 2.2 Tests: `dangers_test` (tier 3 as before, more per tier, no behemoth near Harbour), `survival_test` (packs)
- [x] 2.3 Game scenario `dangers`: Harbour's world without a behemoth; one placed to show it; goldens on purpose

## 3. Pay and the board

- [x] 3.1 `contracts.lua`: pay by tier, the board's "(tier N, risk)"; strings
- [x] 3.2 Tests: `contracts_test` (pay formula, the board label); game scenario `story_start` (the board shows it)

## 4. Docs, QA, CI and deployment

- [x] 4.1 `docs/BALANCE.md` and `docs/IMPROVEMENT_PLAN.md` (phase A as decided)
- [x] 4.2 `tools/qa.sh dangers story_start`; the simulation, physics and navigation hashes and the `aboard_officer_report` golden (no behemoth contact at Harbour's world) updated on purpose
- [ ] 4.3 Push, CI green on every target and the Pages deployment, archive
