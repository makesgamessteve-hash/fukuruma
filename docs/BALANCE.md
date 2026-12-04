# Balance

The game's main rates, and why they sit where they do. `tests/lua/balance_test.lua` checks them against each other, so
changing one cannot quietly break the loop: go out, come back, eat, sleep, and keep the dolls running.

| What | Value | Where |
|------|-------|-------|
| Oxygen on foot | 10 min (a 780 m walk out and back) | `survival.OXYGEN` |
| Filter in toxins (strength 1) | 1.5 min | `survival.FILTER` |
| Suit power | 30 min in mild weather | `survival.POWER` |
| Hunger, fatigue | full after 40 min, 60 min | `living.HUNGER`, `living.FATIGUE` |
| Galley stores | 12 meals (8 hours); a pantry module doubles them | `living.STORES` |
| Biotope crop | ripe after 20 min, 6 rations | `living.CROP`, `living.HARVEST` |
| Engine wear | half after 1 hour of driving (then slower) | `living.WEAR` |
| Life support | adds to the wear: full after 90 min aboard on its own | `living.AIR` |
| A star's tier | 1 to 5 by distance to Harbour's star: under 8, 16, 28, 42 ly, then beyond; the first reach (20 ly) shows tiers 1 to 3 | `universe.TIERS` |
| Dangers by tier | swarms 1/2/3/4/6, snapper beds 2/3/4/5/6, behemoths 0/0/1/1/2, predator packs 1/2/2/3/4; harm per hit the same | `dangers.DENSITY`, `ecology.PACKS` |
| Contract pay | chart 150, sample 240, marvel 320, times 1 + 0.6 per tier above 1 (tier 5: 3.4 times) | `contracts.PAY`, `contracts.TIER_PAY` |
| Sidearm | 3 hits kill; 15 % power a shot; heard 80 m (hostiles alerted, predators hunt) | `ecology.SIDEARM` |
| Shield | takes 70 % of harm; empties the suit in 2 min | `survival.SHIELD` |
| Thieves' raids | only on a doll left alone (Commander over 200 m off): 5/8/12/16/22 % a minute by tier, full after 5 min alone; on the sensors 600 m out, a minute ahead | `thieves.RATE`, `thieves.ALONE`, `thieves.WARNING` |
| A theft | driven 2 to 6 km and parked; 30 to 60 % of each good and sample taken (a looting too) | `thieves.DRIVE`, `thieves.TAKE` |
| Sealed sectors | doors kept shut; life support wears the upkeep 3 times as fast, aboard or not | `living.SEALED` |
| Rival ships | every 15 to 25 min (first after 5 to 10) | `rivals.EVERY`, `rivals.FIRST` |
| Tyrant's tribute | 30 credits (100 at the start) | `story/tyrant.lua` |
| Crew bonuses | a written officer's: 5 to 50 % on one factor (rivals: 10 points); a generated officer's: half that | `data/scripts/crews/<doll>.lua`, `bonus.lua` |
| Officers' threads | a step after 1, 3 and 6 contracts done; the last gives the officer's bonus at 1.5 times | `crews.THREAD` |
| Watches | three of eight hours; officers stand two, their meals staggered by half an hour; a game begins at 08:00 | `crews.where`, `crews.START` |

Rules of thumb:
- Several trips out between meals.
- A meal before a sleep.
- Fighting is the last answer: a kill costs nearly half the suit's power and the report brings the pack; the shield is for emergencies.
- Visitors come, but leave time between them to go out.
- A doll left alone is a risk that grows: come back on the warning, seal it before leaving, or take it with you.
