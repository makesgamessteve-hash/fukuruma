## Why

The design review (`docs/IMPROVEMENT_PLAN.md`, phase E) found that landing sites are chosen blind and that the
officers' threads end without a choice. This change makes both choices informed.

## What Changes

- **The station's scan of the landing sites:** the sites menu lists, for each site, what the Space Station's survey
  resolves within 2.5 km of it:
  - the dangers it resolves, by kind (the largest counts first), and how many faint signatures it cannot resolve;
  - the nearest settlement, its distance and its people's attitude;
  - the ruin's distance;
  - the world's worst weather and its marvel, once in the header.
  A hazard is resolved when its size reaches the survey's resolution (`sensors.SURVEY`, 0.5 m), which grows with its
  distance from the site and with its stealth, so far and small things stay faint.
- **Threads end in a choice:** the last step of every officer's thread (34 written officers and the 12 archetypes of
  generated ones) asks the Commander to choose between two outcomes:
  - the officer's own bonus raised by half (the old payoff);
  - another payoff that fits their story: a second bonus, a one-off of credits, free repairs at the yard, or a yard
    discount.
  The choice is kept and shown on the crews' page.
- **Threads move on by deeds too:** a thread's next step is ready after a number of deeds, where each contract done,
  each new tier reached by a jump, each stolen doll recovered, each marvel found and each raid turned away counts as one.

Out of scope: ageing scan entries (the scan is taken when the menu opens and is never older), a second scan from
other dolls, and officer lines after the choice.

## Capabilities

### New Capabilities

### Modified Capabilities

- `landing-sites`: what the station's survey shows of each site.
- `crews`: threads move on by deeds and end in a choice.

## Impact

`sensors.lua` (`sensors.survey`), `main.lua` (the sites menu), `crews.lua` (deeds, the choice in the bonus index),
`crews/*.lua` (a `close` per officer and archetype), `dialogue/crew.lua` (the closing node, the page), `yard.lua` (the
discount), `thieves.lua`, `marvels.lua` and `universe.lua` (deeds), strings, feedback; tests `crews_test`,
`landing_test` (new); game scenario `landing_scan`.
