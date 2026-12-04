# Improvement plan (after the design review, 2026-12)

This plan answers the design review of 2026-12-03. Each phase below becomes one or more OpenSpec changes in
`openspec/changes/`. They follow the usual rules: `tools/qa.sh` before each push, a game-test scenario for every
player-visible change, and archiving once CI is green.

## The review in one paragraph

Danger is shown well: sensor range and resolution, pings that give you away, contacts that age. But the game is wide
and shallow, and its stated tension ("survive, don't conquer"; "the further down you are, the longer the way back up")
has no teeth:
- Credits run out of uses after 5 to 8 contracts.
- Every world has the same dangers, so each upgrade makes the game easier.
- Fights are cheap (about 2 % suit power a shot).
- Thefts are undone by walking back, and sealing sectors costs nothing.
- Raids come on a hidden timer (every 7 to 15 min, `thieves.EVERY`).
- Contract pay ignores distance and risk (`contracts.PAY` 150/240/320).
- Landing sites are chosen blind, and crew threads end without a choice.

## Decisions taken (by the owner)

| Question | Decision |
|---|---|
| How difficulty rises | **By distance.** Farther stars get harsher hazard tables, denser dangers and higher pay; the board shows each contract's risk. |
| How hard the stakes bite | **Firm but fair.** Raids show on the sensors about 60 s ahead and go for dolls left unattended. Thieves drive a stolen doll kilometres off and take cargo. Sealing costs life support and closes the rooms. A shot costs about 15 % power and alerts the pack. No doll is lost for good. |
| Credit sinks | **Rebuilding dolls, drive and ship upgrades, contract tiers.** No crew wages: the "no hiring" decision (26) stays. |
| Cuts | **Per-people currencies, grime and the bath, and the three build systems merged into one workshop list.** Life-support and engine wear become one upkeep meter. Outposts stay. |

## Phase A: distance and risk (`add-distance-difficulty`)

**As built (2026-12):** the owner chose fixed bands (under 8, 16, 28, 42 ly, then beyond; tiers 4 and 5 need the
drive upgrades), more dangers rather than harsher ones (counts in `docs/BALANCE.md`), and pay by tier only, with a
risk word on the board (calm, rough, deadly). Risk factors per world, weather by tier and pips were left out. The
outline below is the first proposal.

The spine of the plan: it gives the sinks a reason and the stakes a gradient.

- **Tier from distance.**
  - `contracts.tier(star)`: 1 to 5, from the jump distance to Harbour in fixed bands, using the deterministic math
    helpers only.
  - Rings: tier 1 within 3 jumps, tier 5 at the galaxy's far reach.
- **Worlds scale with the tier.**
  - The danger tables in `dangers.lua` and the ecology biome tables gain a per-tier weight, so harsher kinds appear
    farther out: snappers from tier 1, swarms from 2, behemoths from 3, and the worst hazard weather from 4.
  - Signature density scales too, roughly ×1, ×1.3, ×1.7, ×2.2 and ×2.8.
  - Seeds stay named streams from the world seed, and the tier is an input, so a world is still the same world every
    time.
- **Pay scales with tier and risk.**
  - `pay = PAY[kind] × (1 + 0.6 × (tier − 1)) × risk`.
  - Risk is 0.8 to 1.3, from the world's known hazards.
  - A tier-1 chart pays 150; a tier-5 marvel about 1 100.
- **The board shows it.**
  - Each offer shows its tier as pips, its risk as calm, rough or deadly, the jump count and the pay.
  - The marvel no longer always wins: a near marvel pays less than a far chart.
- **Spec deltas:**
  - `contracts`: priced by distance and risk, with the board's risk line;
  - `dangers` and `ecology`: tables by tier;
  - `star-systems`: the tier;
  - a new requirement for the target feeling of each tier.
- **Tests:**
  - Lua: pay is monotonic in tier, and a world's dangers are deterministic for a seed and tier.
  - Game scenario `board_tiers`: the board showing three tiers.

## Phase B: stakes with teeth (`add-firm-stakes`)

**As built (2026-12):** the owner chose boarders only for unattended dolls (sealing is done before leaving), the
stolen doll's beacon kept, and the theft taking a share of the shared stock (dolls carry no goods of their own). The
numbers are in `docs/BALANCE.md`. The outline below is the first proposal.

- **Shots.**
  - `ecology.SIDEARM.power` goes from 0.02 to 0.15.
  - Each shot calls the same alert as an active ping (`sensors` ping alert), at the sidearm's range × 2.
  - Its feedback bundle gets a heavier recoil and a louder report, so the cost is felt.
- **Raids are telegraphed and earned.**
  - The random timer (`thieves.EVERY` and `FIRST`) goes.
  - A raid can start only against a doll that is left unattended: no Commander aboard or within 200 m, and visible to
    thieves (on the surface, not in a hangar).
  - Its chance per minute grows with the tier and with time left alone.
  - The raiders show on the sensors as an approaching contact about 60 s before arrival, with the ship AI's warning,
    so the player can go back, seal or recall.
- **Thefts cost something.**
  - A stolen doll is driven 2 to 6 km away, in a direction from its seeded stream, and parked.
  - A share of its cargo (goods and samples, 30 to 60 %) is gone.
  - The sensors keep a stale contact where it was last seen.
  - Getting it back means going after it. Nothing is lost for good: the doll is always recoverable.
- **Sealing costs something.**
  - While sectors are sealed, the rooms behind the seal are closed: no bed, galley or workshop.
  - Life support drains about ×3 on the merged upkeep meter (Phase D).
  - Sealing is a choice to hold out, not a free win.
- **Spec deltas:**
  - `thieves-and-boarding`: Thefts, Sealed sectors, a new Raid warning requirement;
  - `ecology`: the sidearm;
  - `sensor-system`: shots alert.
  - The open spec gap "whether a doll can be lost for good" is answered: never; the cost is the time to fetch it and
    the cargo.
- **Tests:**
  - Lua: raids only on unattended dolls, and the warning comes ≥ 55 s before contact.
  - Game scenario `raid_warning`: the contact, the warning line, and the stolen doll's stale marker.
  - Bot playthroughs must still finish: `tools/bots` gets a "return to unattended doll on warning" habit.

## Phase C: credit sinks (`add-credit-sinks`)

**As built (2026-12):** the owner chose the drive bought with credits instead of research (three steps: 600, 2 000,
5 000), licences at the planned prices, damage that slows a doll and halves its sensors when wrecked (it still
deploys), and a yard desk of its own in the concourse. Jump charge time, hold size and a sensor ladder were left out
(the game has no charge time or hold size); so were fewer bays and refits. The model and its table are in
`docs/BALANCE.md`. The outline below is the first proposal.

All three sinks are bought at Harbour.

- **Rebuilding dolls.**
  - Damage from sinkholes, fire and raids leaves a doll damaged: slower, with fewer bays and lower sensor range.
  - A Harbour yard repairs it for credits scaled by the doll's size: Walker 200, up to Jump Ship 3 000.
  - A station or doll looted of its modules can be refitted.
  - This is the repeating sink, and it grows with the risks Phase B adds.
- **Drive and ship upgrades.** A short ladder of five steps each, priced from 400 up to about 6 000:
  - jump range, which opens farther tiers sooner;
  - jump charge time;
  - Jump Ship sensor range;
  - hold size.
  - The drive's range caps which tiers a contract may be offered from, so pay and reach climb together.
- **Contract tiers.**
  - A licence per tier from 2 to 5 (500, 1 500, 3 500 and 7 000).
  - The board offers contracts only up to the highest tier held.
  - This gates the distance curve behind money and makes the first far contract an event.
- **Economy check:** `docs/BALANCE.md` gets a 20-contract table of credits in against sinks. A Lua test runs the
  model and asserts that no tier's sinks are exhausted before contract 15.
- **Spec deltas:**
  - `trading`: the yard and the upgrades;
  - `contracts`: licences;
  - `progression`: the drive ladder;
  - a new `doll-damage` requirement in `doll-chain`.

## Phase D: subtraction (`simplify-economy-and-needs`)

Do this before Phase C ships, so the sinks land in the simpler economy.

- **One currency.**
  - People's currencies and the exchange go (`economy.lua` exchange, `factions` currencies).
  - Markets price in credits.
  - Standing with a people gives a discount of up to 20 %.
  - Saves from older versions convert any held currency to credits at the old rate, so no data is lost.
- **No grime.**
  - `living.lua` loses grime, the bath's act and `warn.filthy`.
  - Needs become hunger and fatigue only.
  - Baths stay as rooms for looks; their fixture no longer offers a use.
- **One workshop list.**
  - Recipes, outpost modules and doll modules become one list in the workshop menu, grouped by where the result goes:
    suit, doll, outpost.
  - The three registries become one, `economy.WORKSHOP`, whose entries say where they go (`goes`). No mod used the old
    ones, so they are not mapped.
- **One upkeep meter.**
  - Engine wear and life-support wear become one "upkeep" per doll, fixed at its engine room.
  - Sealing (Phase B) and long trips drain it.
- **Spec deltas:**
  - REMOVED requirements in `factions` and `exosuit-survival` (grime);
  - MODIFIED in `crafting`, `trading` and `vessel-interiors`;
  - `mods` gets the registry mapping.
- **Tests:**
  - save migration;
  - mod mapping;
  - a game scenario `workshop_one_list`.
  - Goldens of the old menus change on purpose.

## Phase E: informed decisions (`add-informed-choices`)

**As built (2026-12):** the sites menu shows the Space Station's survey of each site (the dangers it resolves within
2.5 km by kind, faint signatures, the nearest settlement and its attitude, the ruin) and the world's worst weather and
marvel; a hazard resolves when its size reaches 0.5 m, more with distance and stealth. The owner chose a mix of
payoffs per officer (the own bonus raised by half, or a second bonus, credits, a free yard repair or a yard discount),
closing choices for the 12 archetypes too, and all four deeds (a new tier, a recovery, a marvel, a raid turned away)
alongside contracts; and to review the 46 choices on `main` after the push. The scan is tested in the existing `sites`
scenario and the choice in `aboard`, not a new `landing_scan`; the scan does not age (it is taken when the menu opens).

- **Landing sites show the station scan.**
  - Before the choice, each candidate site lists what the Space Station's sensors resolve:
    - danger signatures by size;
    - a settlement and its attitude;
    - a ruin or marvel;
    - the hazard weather.
  - Each entry carries the same age and resolution rules as `sensor-system`, so a far, small site is uncertain.
  - The choice is informed, not blind.
- **Officer threads end in a choice.**
  - Each of the 34 written officers' final thread step offers two outcomes: one of two bonuses, or a bonus against a
    story effect.
  - Example: a contact who later offers a discount at Harbour.
  - Threads advance by events (a tier first reached, a theft recovered) as well as counts.
  - This is a writing pass over `data/scripts/crews/*.lua`, plus a dialogue node per officer.
- **Spec deltas:**
  - `landing-sites`: what the player knows;
  - `crews` and `story-threads`: the closing choice.
- **Tests:**
  - Lua: every officer has a closing choice with two distinct outcomes.
  - Game scenario `landing_scan`.

## Phase F: specs and playtest

**As built (2026-12):** the `experience` spec and the `ending` spec's free-play requirement are written
(`add-playtest-checks`); `tools/bots` print three checks per run, `docs/PLAYTEST.md` is the owner's playtest sheet. The
bots had been stuck since the Crown bridge was added (the seat is up a lift); that is fixed. A first contract takes 7.5
minutes of game time (21 to 24 for the slower strategies); no trip on foot ended by the air running out; the contracts
bots buy a licence and a drive step within 5 to 7 contracts (15 do not fit the three-hour budget, so the check passes on
two kinds at any count and fails only after 15 without). Still open: runs 4, 5 and 9 end "stuck" (a land explorer that
circles on a random site, a sample or a recovery the bot cannot finish), and the owner's playtest.

- **Spec gaps closed**, partly in the phases above:
  - the target feeling of each stage (board, descent, on foot, return) in `story-start` or a new `experience` spec;
  - difficulty (A);
  - losing dolls (B);
  - what the player knows (A, E);
  - raid warnings (B);
  - free play after the ending: higher tiers stay open, and their licences and upgrades carry on.
- **Player-facing checks**, new bot assertions in `tools/bots`:
  - a tier-1 contract takes ≤ 25 min of game time;
  - a trip on foot ends because of a choice (return on low power or warning), not a timeout;
  - by contract 15, credits have been spent on at least two sinks.
- **The human playtest (the owner).** Three contracts in a row, logging minutes on:
  - deploying, boarding and autopilot;
  - needs and upkeep;
  - decisions on foot.

  The question: is the six-doll descent still a pleasure on the third contract, or a commute? If it is a commute, the
  follow-up (not planned here) is a "fast descent" for dolls already explored.

## Order and size

| Order | Change | Size | Depends on |
|---|---|---|---|
| 1 | D `simplify-economy-and-needs` | medium (removal, migration) | none |
| 2 | A `add-distance-difficulty` | medium | none |
| 3 | B `add-firm-stakes` | medium | D's upkeep meter |
| 4 | C `add-credit-sinks` | large | A, B, D |
| 5 | E `add-informed-choices` | large (writing) | A |
| 6 | F checks and the playtest | small, then the owner | all |

Each change ends with the milestone QA (`tools/qa.sh milestone`), because the bots and the balance shift.

## Still open (asked when each change is proposed)

- The exact tier bands and the danger kinds per tier (A): proposed above and tuned after the bot runs.
- The prices (C): the numbers above are a first cut for the 20-contract table.
- Whether a damaged doll may still be deployed, and how slow it is (C).
- The officers' closing choices (E): written per officer and shown to the owner before merging.
- Fast descent, only if the playtest says the descent is a commute.
