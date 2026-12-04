## ADDED Requirements

### Requirement: Contracts priced by distance
A contract's pay SHALL be its kind's base pay times 1 + 0.6 × (tier − 1), where tier is its star's tier, times the
pay bonuses already held.

#### Scenario: Farther pays more
- **WHEN** two chart contracts are offered, to a tier 1 and a tier 3 star
- **THEN** the tier 3 one pays 2.2 times as much

### Requirement: The board shows the tier and risk
Each offer on the mission board SHALL show its star's tier and a risk word: calm for tiers 1 and 2, rough for tier 3,
deadly for tiers 4 and 5.

#### Scenario: The first contract
- **WHEN** a new game's Commander opens the board
- **THEN** the first offer reads "(tier 1, calm)"
