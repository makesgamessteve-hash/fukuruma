## ADDED Requirements

### Requirement: Licences
The mission board SHALL offer contracts only to stars whose tier is at most the highest tier licensed. A new game
SHALL hold tier 1. Licences for tiers 2, 3, 4 and 5 SHALL cost 500, 1 500, 3 500 and 7 000 credits at the Harbour
yard, each only after the one before. Buying a licence while no contract is held SHALL post new offers.

#### Scenario: A new game's board
- **WHEN** a new game's Commander opens the board
- **THEN** every offer is to a tier 1 star

#### Scenario: The tier 2 licence
- **WHEN** the Commander buys the tier 2 licence
- **THEN** the board's new offers include a tier 2 star
