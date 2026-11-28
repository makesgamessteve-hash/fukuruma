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
A story game SHALL show one line saying what to do next for the contract held, or to take one.

#### Scenario: Leaving Harbour
- **WHEN** the Commander has taken a contract and stands in Harbour
- **THEN** the journal says to take the tram to the Jump Ship
