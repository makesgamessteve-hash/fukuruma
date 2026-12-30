# contracts Specification

## Purpose

The Survey's contracts taken at Harbour's mission board, done in their star's system and paid on hand-in, and the journal line that says what to do next.

## Requirements

### Requirement: The mission board
Harbour's concourse SHALL have a mission board that offers three survey contracts at a time, each naming a star
within the drive's reach and a task there (chart a world, or take a sample). The Commander SHALL hold one contract at
a time.

#### Scenario: A first contract
- **WHEN** a new game's Commander uses the board
- **THEN** three contracts are offered, the first to the nearest star, to be charted

### Requirement: Doing and handing in a contract
A contract's task SHALL be done only in its star's system. A done contract SHALL be handed in at the board for its pay
in credits, after which new contracts are posted.

#### Scenario: Charted
- **WHEN** the Commander sets foot on a world of the contract's star
- **THEN** the contract is done, and at the board it is paid

### Requirement: The journal
A story game SHALL show one line saying what to do next for the contract held, or the way to Harbour to take one.

#### Scenario: Leaving Harbour
- **WHEN** the Commander has taken a contract and stands in Harbour
- **THEN** the journal says to take the tram to the Jump Ship

#### Scenario: No contract yet
- **WHEN** the Commander holds no contract and is away from Harbour
- **THEN** the journal gives the next step up the chain to Harbour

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
