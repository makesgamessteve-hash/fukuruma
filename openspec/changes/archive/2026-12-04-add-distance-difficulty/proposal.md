## Why

The design review (`docs/IMPROVEMENT_PLAN.md`, phase A) found that every world has the same dangers, so each upgrade
makes the game easier, and that contract pay ignores distance and risk. Difficulty should rise with distance from
Harbour: farther stars are more dangerous and pay more, and the board says so.

## What Changes

- A star's **tier**, 1 to 5, from its distance to Harbour's star in fixed bands: under 8 ly, 8–16, 16–28, 28–42 and
  42 or more. The first drive reach (20 ly) shows tiers 1 to 3; tier 4 needs the first drive upgrade, tier 5 the
  second.
- **Denser dangers by tier** (harm per hit unchanged): swarms 1/2/3/4/6, snapper beds 2/3/4/5/6, behemoths
  0/0/1/1/2, predator packs 1/2/2/3/4. Tier 3 keeps today's numbers. A world is still the same world every time.
- **Pay by tier:** `pay = PAY[kind] × (1 + 0.6 × (tier − 1))`, with the existing bonuses.
- **The board shows it:** each offer reads "(tier N, calm|rough|deadly)".

Out of scope: harm scaling per tier, world-specific risk factors, weather by tier, licences and other credit sinks
(phase C), and the stakes (phase B).

## Capabilities

### New Capabilities

### Modified Capabilities

- `star-systems`: a star's tier.
- `dangers`: hazard density by tier.
- `ecology`: predator packs by tier.
- `contracts`: pay by tier; the board shows tier and risk.

## Impact

`universe.lua`, `dangers.lua`, `ecology.lua`, `contracts.lua`, strings; Lua tests (`dangers`, `contracts`,
`survival`); game scenarios `dangers` and `story_start` with their goldens; `docs/BALANCE.md`.
