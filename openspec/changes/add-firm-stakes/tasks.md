## 1. Shots

- [x] 1.1 `ecology.SIDEARM`: 15 % power, heard 80 m (`sensors.alert`; predators hunt); heavier `shot` feedback
- [x] 1.2 Tests: `survival_test` (cost, the report), `balance_test`

## 2. Raids earned and telegraphed

- [x] 2.1 `thieves.lua`: no timer; unattended dolls only; chance by time alone and tier; the raiders' contact and the
  warning; turned away by coming back or recalling; the visor shows the raiders however far
- [x] 2.2 Thefts: 2 to 6 km towards the hideout; a share of the stock (and the same for a looted cargo deck)
- [x] 2.3 Tests: `civilisations_test` (raids), game scenario `civilisations` (`civ_raid_warning`, the theft's share)

## 3. Sealing costs

- [x] 3.1 The seal toggles; sealed doors stay shut (`chain.sealed`); upkeep ×3 (`living.SEALED`); sealed: boarded
- [x] 3.2 Tests: `civilisations_test` (sealed before leaving, unsealing)

## 4. Bots, docs, QA, CI and deployment

- [x] 4.1 `tools/bots`: back to a doll on a raid warning; counts of warnings and raids turned away
- [x] 4.2 `docs/BALANCE.md`, `docs/IMPROVEMENT_PLAN.md` (phase B as built)
- [x] 4.3 `tools/qa.sh civilisations aboard style` and every slow scenario locally; goldens (civ_*, aboard, survival_sidearm) and the three state hashes changed on purpose
- [ ] 4.4 Push, CI green on every target and the Pages deployment, archive
