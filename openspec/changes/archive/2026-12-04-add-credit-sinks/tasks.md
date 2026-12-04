## 1. The yard

- [x] 1.1 `yard.lua`: state (drive steps, licence), the desk's menu, prices; old saves' researched drive steps
- [x] 1.2 The desk: a fixture at the concourse's front-right stall, a screen and an amber sign; strings, feedback, ship AI
- [x] 1.3 Tests: `yard_test`; game scenario `yard` (`yard_desk`, `yard_menu`)

## 2. The drive

- [x] 2.1 `universe.range_factor` from the yard; the three drive projects removed from the research tree
- [x] 2.2 Tests: `yard_test`, `progression_test`, `secrets_test`

## 3. Licences

- [x] 3.1 `contracts.lua`: offers only up to the licensed tier; a licence posts new offers
- [x] 3.2 Tests: `yard_test`, `contracts_test`; game scenario `yard`

## 4. Damage

- [x] 4.1 `chain.damaged`: speed and sensor range; damage kept in the hold and deployed with the doll
- [x] 4.2 Tests: `yard_test`

## 5. Economy, docs, QA, CI and deployment

- [x] 5.1 `balance_test`: the 20-contract model; `docs/BALANCE.md` table
- [x] 5.2 `docs/IMPROVEMENT_PLAN.md` (phase C as built), `docs/BALANCE.md` rows
- [x] 5.3 `tools/qa.sh yard story_start` and the slow scenarios; goldens changed on purpose
- [x] 5.4 Push, CI green on every target and the Pages deployment, archive
