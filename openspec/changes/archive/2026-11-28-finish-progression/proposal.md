# Proposal

## Why

M12 left currencies per faction and doll modules beyond the sensor suites open. The owner asked to finish everything
open.

## What Changes

- **Currencies.** Credits stay the spacefarers' money. Each native people has its own currency, with a name ("Ixdun
  shells") and a value in credits from its seed.
  - Their markets price in it.
  - The market's new Exchange turns 10 credits into their money, or 10 of theirs into credits; the exchange keeps 10 %.
  - The wallet is kept with the economy (made when missing for older saves).
- **Doll modules.** Fitted in the workshop to the doll the Commander is in, from goods:
  - booster engines: a quarter more top speed;
  - armour plating: half the damage from below;
  - a pantry: a second galley's worth of meals;
  - air scrubbers: life support wears half as fast.
  - Their effects are read where they matter (`living.lua`, `survival.lua`).

## Capabilities

### Modified Capabilities
- `trading`, `crafting`.

## Impact

- `economy.lua`, `living.lua`, `survival.lua`. Tests: progression Lua tests and scenario.
