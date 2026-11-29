# secrets Specification

## Purpose

Finds too small for any sensors but the Exosuit's: hidden caches, Maker shards and the sibling's field notes, with their lore in the codex.

## Requirements

### Requirement: Hidden finds
Every new world SHALL hide two caches and a Maker shard, and in a story game one of the sibling's field notes, too small
for any sensors but the Exosuit's. Taking one on foot SHALL give its reward, show its text and record its lore.

#### Scenario: A Maker shard
- **WHEN** the Commander takes a Maker shard
- **THEN** an exotic sample is aboard, a line of the Makers' lore is shown, and the shard is gone from the sensors

### Requirement: A deeper progression
The research tree SHALL hold twenty projects or more in tiers, including longer-lasting suit power and oxygen; power
cells and air canisters SHALL refill the suit when its power or oxygen runs out.

#### Scenario: A power cell
- **WHEN** the suit's power runs out with a power cell in the stores
- **THEN** the power is full again and one cell fewer is left
