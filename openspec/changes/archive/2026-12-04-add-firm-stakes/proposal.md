## Why

The design review (`docs/IMPROVEMENT_PLAN.md`, phase B) found the stakes toothless: a shot cost about 2 % of the
suit's power, raids came on a hidden timer, a stolen doll was undone by walking back, and sealing cost nothing.
The owner chose "firm but fair": costs that bite, warnings that give a choice, and no doll lost for good.

## What Changes

- **Shots:** the sidearm costs 15 % of the suit's power a shot, and its report carries 80 m: hostiles there are
  alerted and predators hunt. Its feedback is heavier (more shake and rumble, a louder report).
- **Raids are earned and telegraphed:** the timer (`thieves.FIRST`, `thieves.EVERY`) goes. A raid comes only for a doll
  left unattended on the ground (nobody aboard, the Commander more than 200 m off). Its chance a minute grows with the
  time the doll is left alone (full after 5 min) and the star's tier (5 % to 22 %). The raiders show on the sensors
  600 m out a minute before they reach it, with a warning; if the Commander gets back to it or recalls it, they turn
  away. Boarding parties likewise come only for unattended dolls.
- **Thefts cost something:** a stolen doll is driven 2 to 6 km towards the hideout and parked; 30 to 60 % of each good
  and sample in the stock is taken. A looted cargo deck takes the same share. The beacon still shows the doll.
- **Sealing costs something:** the seal command (L) toggles; while a doll is sealed its doors stay shut (no bed,
  galley or workshop behind them) and its life support works three times as hard on the upkeep meter, aboard or not.
  A sealed doll is always boarded, never driven off, and the boarders give up.
- The bots walk back to a doll on a raid warning.

Out of scope: per-doll cargo (the stock is shared), losing a doll for good (never), and the credit sinks (phase C).

## Capabilities

### New Capabilities

### Modified Capabilities

- `thieves-and-boarding`: thefts, boarding, sealing; raid warnings.
- `exosuit-survival`: the sidearm's cost and report.

## Impact

`thieves.lua`, `ecology.lua`, `sensors.lua` (`sensors.alert`), `living.lua` (sealed upkeep), `chain.lua` (sealed
doors), `ship_ai.lua`, `feedback.lua`, `main.lua` (raider contacts on the visor), strings; Lua tests
(`civilisations`, `survival`, `balance`); game scenario `civilisations` and its goldens; `tools/bots`;
`docs/BALANCE.md`.
